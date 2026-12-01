import AppKit
import Foundation
import SwiftUI

/// Optional deterministic acceptance mode parsed from CLI arguments for on-screen verification.
public struct AcceptanceLaunchConfig: Sendable, Equatable {
    public let forcedState: String?
    public let populateSampleData: Bool
    public let dumpDiagnosticsPath: String?
    public let snapshotPath: String?
    public let forcedPointerNormalized: CGPoint?
    public let enableAllTabs: Bool
    public let showOnboardingSnapshot: Bool
    public let forcedLanguage: AppLanguage?

    public init(arguments: [String] = CommandLine.arguments) {
        var state: String?
        var populate = false
        var diag: String?
        var snap: String?
        var pointer: CGPoint?
        var allTabs = false
        var onboardingSnap = false
        var langOverride: AppLanguage?
        var idx = 1
        while idx < arguments.count {
            switch arguments[idx] {
            case "--acceptance-state":
                if idx + 1 < arguments.count {
                    state = arguments[idx + 1]
                    idx += 1
                }
            case "--acceptance-populate":
                populate = true
            case "--acceptance-all-tabs":
                allTabs = true
            case "--acceptance-onboarding":
                onboardingSnap = true
            case "--acceptance-lang":
                if idx + 1 < arguments.count {
                    let raw = arguments[idx + 1].lowercased()
                    langOverride = (raw == "en" || raw == "english") ? .english : (raw == "tr" || raw == "turkish" ? .turkish : .system)
                    idx += 1
                }
            case "--acceptance-diagnostics":
                if idx + 1 < arguments.count {
                    diag = arguments[idx + 1]
                    idx += 1
                }
            case "--acceptance-snapshot":
                if idx + 1 < arguments.count {
                    snap = arguments[idx + 1]
                    idx += 1
                }
            case "--acceptance-pointer":
                if idx + 1 < arguments.count {
                    let comps = arguments[idx + 1].split(separator: ",")
                    if comps.count == 2,
                       let x = Double(comps[0]),
                       let y = Double(comps[1]) {
                        pointer = CGPoint(x: x, y: y)
                    }
                    idx += 1
                }
            default:
                break
            }
            idx += 1
        }
        self.forcedState = state
        self.populateSampleData = populate
        self.dumpDiagnosticsPath = diag
        self.snapshotPath = snap
        self.forcedPointerNormalized = pointer
        self.enableAllTabs = allTabs
        self.showOnboardingSnapshot = onboardingSnap
        self.forcedLanguage = langOverride
    }
}

@MainActor
public final class NotchFlowCoordinator: NSObject, NSApplicationDelegate {
    public let settings: AppSettings
    public let store: NotchStore
    public let media = MediaController()
    public let camera = CameraMirrorController()
    public let shelf = FileShelfStore()
    public let calendar = CalendarService()
    public let hudMonitor = SystemHUDMonitor()
    public let focus = FocusTimerController()
    public let tools = QuickToolsController()
    public let clipboard = ClipboardController()
    public let liveActivity = LiveActivityController()
    public let performance = PerformanceMonitor()

    private var panel: NotchPanel?
    private var hoverController: HoverController?
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var currentGeometry: NotchGeometry?
    private var screenObserver: NSObjectProtocol?
    private let acceptanceConfig: AcceptanceLaunchConfig

    public override init() {
        let cfg = AcceptanceLaunchConfig()
        self.acceptanceConfig = cfg
        // Use ephemeral defaults during acceptance runs so acceptance flags never pollute real user preferences.
        let defaultsStore: UserDefaults = (cfg.forcedState != nil || cfg.enableAllTabs || cfg.showOnboardingSnapshot)
            ? (UserDefaults(suiteName: "dev.notchflow.acceptance") ?? .standard)
            : .standard
        let appSettings = AppSettings(defaults: defaultsStore)
        self.settings = appSettings
        self.store = NotchStore(initialState: NotchState(
            hasNotchedScreen: false,
            phase: .hidden,
            activeTab: appSettings.pinnedTabs.first ?? .home,
            isMediaPlaying: false,
            showAmbientPill: appSettings.showAmbientMediaPill
        ))
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        if let forcedLang = acceptanceConfig.forcedLanguage {
            settings.language = forcedLang
        }
        if acceptanceConfig.enableAllTabs {
            settings.pinnedTabs = NotchTab.allCases
        }

        wireCallbacks()
        startEnabledModules()
        setupScreenObserver()
        rebuildWindowForCurrentScreen()
        startHoverController()

        if acceptanceConfig.populateSampleData {
            populateAcceptanceData()
        }
        if let forced = acceptanceConfig.forcedState {
            applyAcceptanceState(forced)
        }
        if let ptr = acceptanceConfig.forcedPointerNormalized {
            let def = LiquidPhysics.deformation(
                nx: ptr.x,
                ny: ptr.y,
                outsideDistance: 0,
                phase: store.state.phase,
                intensityMultiplier: settings.elasticityPreset.multiplier
            )
            store.updateLiquidDeformation(def, isPulling: true)
        }

        if acceptanceConfig.showOnboardingSnapshot {
            let stepIdx = acceptanceConfig.forcedState == "onboarding-step2" ? 1 : 0
            openOnboardingWindow(initialStep: stepIdx)
        } else if acceptanceConfig.forcedState == nil && !settings.hasCompletedOnboarding {
            openOnboardingWindow(initialStep: 0)
        }

        refreshPerformanceMetrics()

        if let diagPath = acceptanceConfig.dumpDiagnosticsPath {
            writeDiagnostics(to: diagPath)
        }
        if let snapPath = acceptanceConfig.snapshotPath {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                guard let self else { return }
                if self.acceptanceConfig.showOnboardingSnapshot,
                   let view = self.onboardingWindow?.contentView {
                    self.capturePlainViewSnapshot(view, to: snapPath)
                } else {
                    self.capturePanelSnapshot(to: snapPath)
                }
            }
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        camera.deactivate()
        hoverController?.stop()
        media.stop()
        calendar.stop()
        hudMonitor.stop()
        tools.stop()
        clipboard.stop()
        liveActivity.stop()
        if let obs = screenObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    // MARK: - Wiring

    private func wireCallbacks() {
        store.onCameraActiveChanged = { [weak self] active in
            guard let self else { return }
            if active {
                self.camera.activate()
            } else {
                self.camera.deactivate()
            }
        }

        store.onPhaseChanged = { [weak self] phase in
            guard let self else { return }
            self.panel?.setInteractive(phase.isInteractive)
            if self.acceptanceConfig.forcedState == nil {
                self.hoverController?.setActivePointerTracking(phase.isInteractive)
            }
            if phase == .expanded {
                self.media.onNotchExpanded()
                self.calendar.onNotchExpanded()
                self.tools.onNotchExpanded()
                self.clipboard.onNotchExpanded()
            } else {
                self.clipboard.activeQRCodeURL = nil
                self.tools.onNotchCollapsed()
            }
        }

        media.onPlaybackStateChanged = { [weak self] playing in
            self?.store.send(.mediaPlaybackChanged(isPlaying: playing))
        }

        media.onTrackChanged = { [weak self] track in
            guard let self, self.settings.enableSystemHUD else { return }
            self.store.send(.peekTriggered(.trackChanged(title: track.title, artist: track.artist)))
        }

        hudMonitor.onPowerPluggedChanged = { [weak self] status in
            guard let self, self.settings.enableSystemHUD else { return }
            self.store.send(.peekTriggered(.battery(percent: status.percent, isCharging: status.isCharging || status.isPluggedIn)))
        }

        focus.onRunningStateChanged = { [weak self] running in
            self?.store.send(.focusRunningChanged(isRunning: running))
        }

        focus.onCompleted = { [weak self] label in
            self?.store.send(.peekTriggered(.focusFinished(label: label)))
        }

        tools.onRequestCollapseBeforeCapture = { [weak self] in
            self?.store.send(.hoverExited)
        }

        tools.onStatusBanner = { [weak self] icon, msg in
            guard let self, self.settings.enableSystemHUD else { return }
            self.store.send(.peekTriggered(.statusBanner(icon: icon, message: msg)))
        }

        tools.onScreenshotCaptured = { [weak self] pngData, width, height in
            self?.clipboard.pushImage(pngData: pngData, width: width, height: height)
        }

        shelf.onMagicActionFinished = { [weak self] msg in
            guard let self, self.settings.enableSystemHUD else { return }
            self.store.send(.peekTriggered(.statusBanner(icon: "wand.and.stars", message: msg)))
        }

        liveActivity.onActiveStateChanged = { [weak self] active in
            self?.store.send(.liveActivityChanged(active: active))
        }

        liveActivity.onFinishedPeek = { [weak self] title, success in
            guard let self, self.settings.enableSystemHUD else { return }
            self.store.send(.peekTriggered(.liveActivityFinished(title: title, success: success)))
        }
    }

    private func startEnabledModules() {
        if settings.isTabEnabled(.home) { media.start() } else { media.stop() }
        if settings.isTabEnabled(.calendar) { calendar.start() } else { calendar.stop() }
        if settings.isTabEnabled(.tools) { tools.start() } else { tools.stop() }
        if settings.isTabEnabled(.clipboard) { clipboard.start() } else { clipboard.stop() }
        if settings.enableSystemHUD { hudMonitor.start() } else { hudMonitor.stop() }
        if settings.enableLiveActivity { liveActivity.start() } else { liveActivity.stop() }
    }

    private func refreshPerformanceMetrics() {
        performance.sample(
            activeModuleCount: settings.pinnedTabs.count,
            isCameraAsleep: !camera.isSessionActive,
            isPointerSamplerAsleep: !store.state.phase.isInteractive
        )
    }

    private func setupScreenObserver() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.rebuildWindowForCurrentScreen()
            }
        }
    }

    private func rebuildWindowForCurrentScreen() {
        guard let geometry = ScreenNotchDetector.detectCurrentNotch() else {
            currentGeometry = nil
            store.send(.screenAvailabilityChanged(hasNotchedScreen: false))
            panel?.orderOut(nil)
            return
        }

        currentGeometry = geometry
        store.send(.screenAvailabilityChanged(hasNotchedScreen: true))

        let windowFrame = geometry.hostWindowFrame(maxSize: NotchDimensions.hostMaxSize)
        if panel == nil {
            panel = NotchPanel(contentRect: windowFrame)
        } else {
            panel?.setFrame(windowFrame, display: false)
        }

        let rootView = NotchRootView(
            store: store,
            settings: settings,
            geometry: geometry,
            media: media,
            camera: camera,
            shelf: shelf,
            calendar: calendar,
            focus: focus,
            tools: tools,
            clipboard: clipboard,
            liveActivity: liveActivity,
            onOpenSettings: { [weak self] in
                self?.openSettingsWindow()
            }
        )

        let hosting = NSHostingView(rootView: rootView)
        hosting.frame = CGRect(origin: .zero, size: windowFrame.size)
        panel?.contentView = hosting
        panel?.setInteractive(store.state.phase.isInteractive)
        panel?.orderFrontRegardless()
    }

    private func currentExpandedSize(geo: NotchGeometry) -> CGSize {
        let split = settings.wingSplit
        return NotchDimensions.expandedSize(
            for: store.state.activeTab,
            headerHeight: max(geo.notchHeight, 34),
            notchWidth: geo.notchWidth,
            leftTabs: split.left,
            rightTabs: split.right
        )
    }

    private func startHoverController() {
        let controller = HoverController(
            settings: settings,
            geometryProvider: { [weak self] in self?.currentGeometry },
            expandedRectProvider: { [weak self] in
                guard let self, let geo = self.currentGeometry else { return .zero }
                return geo.topCenteredRect(size: self.currentExpandedSize(geo: geo))
            },
            visibleRectProvider: { [weak self] in
                guard let self, let geo = self.currentGeometry else { return .zero }
                let flushW = geo.notchWidth + 16
                let baseH = max(geo.notchHeight, 34)
                let size: CGSize
                switch self.store.state.phase {
                case .hidden: size = .zero
                case .idle: size = CGSize(width: flushW, height: baseH)
                case .ambient:
                    if self.settings.ambientPillStyle == .belowNotch {
                        size = CGSize(width: flushW, height: baseH + 24)
                    } else {
                        let extra: CGFloat = (self.focus.isRunning || self.liveActivity.currentActivity != nil) ? 92 : 66
                        size = CGSize(width: flushW + extra, height: baseH)
                    }
                case .peek: size = CGSize(width: max(flushW + 132, NotchDimensions.peekSize.width), height: baseH + 46)
                case .dropZone: size = CGSize(width: max(flushW + 144, NotchDimensions.dropZoneSize.width), height: baseH + 74)
                case .expanded:
                    size = self.currentExpandedSize(geo: geo)
                }
                return geo.topCenteredRect(size: size)
            },
            phaseProvider: { [weak self] in
                self?.store.state.phase ?? .hidden
            },
            isExpandedProvider: { [weak self] in
                guard let self else { return false }
                return self.store.state.phase == .expanded || self.store.state.phase == .dropZone
            }
        )

        controller.onShouldOpen = { [weak self] in
            self?.store.send(.hoverEntered)
        }
        controller.onShouldClose = { [weak self] in
            self?.store.send(.hoverExited)
        }
        controller.onFileDragHoveringNotch = { [weak self] hovering in
            self?.store.send(hovering ? .fileDragEntered : .fileDragExited)
        }
        controller.onLiquidDeformationChanged = { [weak self] deformation, pulling in
            self?.store.updateLiquidDeformation(deformation, isPulling: pulling)
        }
        controller.onMenuBarHoverChanged = { [weak self] isHoveringMenuBar in
            self?.store.send(.menuBarHoverChanged(isHoveringMenuBar: isHoveringMenuBar))
        }

        if acceptanceConfig.forcedState == nil {
            controller.start()
        }
        self.hoverController = controller
    }

    private func openOnboardingWindow(initialStep: Int = 0) {
        if let existing = onboardingWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let model = OnboardingViewModel(initialStep: initialStep)
        model.onRestoreWindowFront = { [weak self] in
            guard let self, let win = self.onboardingWindow else { return }
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }

        let view = OnboardingView(
            settings: settings,
            model: model,
            notchWidth: currentGeometry?.notchWidth ?? 180,
            onFinish: { [weak self] in
                guard let self else { return }
                self.onboardingWindow?.close()
                self.onboardingWindow = nil
                self.startEnabledModules()
                self.calendar.start()
            }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 580, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.t("NotchFlow Kurulum", "NotchFlow Setup")
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.level = .floating
        window.collectionBehavior = [.moveToActiveSpace]
        window.center()
        window.contentView = NSHostingView(rootView: view)
        onboardingWindow = window
        window.makeKeyAndOrderFront(nil)
        if !acceptanceConfig.showOnboardingSnapshot {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func openSettingsWindow() {
        refreshPerformanceMetrics()

        if let existing = settingsWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = SettingsView(
            settings: settings,
            performance: performance,
            notchWidth: currentGeometry?.notchWidth ?? 180,
            onSettingsChanged: { [weak self] in
                guard let self else { return }
                self.store.send(.ambientSettingChanged(enabled: self.settings.showAmbientMediaPill))
                self.startEnabledModules()
                if !self.settings.isTabEnabled(self.store.state.activeTab) {
                    self.store.send(.selectTab(self.settings.pinnedTabs.first ?? .home))
                }
                self.refreshPerformanceMetrics()
            },
            onRefreshPerformance: { [weak self] in
                self?.refreshPerformanceMetrics()
            },
            onOpenWalkthrough: { [weak self] in
                self?.openOnboardingWindow()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 660),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.t("NotchFlow Ayarları", "NotchFlow Settings")
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.moveToActiveSpace]
        window.center()
        window.contentView = NSHostingView(rootView: view)
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Acceptance Verification Harness

    private func populateAcceptanceData() {
        media.injectPreviewTrack(MediaTrack(
            title: "Midnight City",
            artist: "M83",
            album: "Hurry Up, We're Dreaming",
            duration: 243,
            elapsedTime: 96,
            elapsedTimestamp: .now,
            isPlaying: true,
            source: .spotify,
            appName: "Spotify",
            artworkData: nil
        ))
        calendar.injectPreviewEvents([
            CalendarEventItem(
                id: "acc-1",
                title: "Ürün & Tasarım Senkronizasyonu",
                startDate: Date().addingTimeInterval(15 * 60),
                endDate: Date().addingTimeInterval(45 * 60),
                meetingURL: URL(string: "https://meet.google.com/abc-defg-hij")
            )
        ])
        shelf.add(urls: [
            URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app"),
            URL(fileURLWithPath: "/Applications/Safari.app")
        ])
        clipboard.injectPreviewEntries([
            "#3B82F6",
            "https://github.com/notchflow/notchflow",
            "swift test --disable-sandbox"
        ])
    }

    private func applyAcceptanceState(_ stateName: String) {
        switch stateName {
        case "idle":
            store.send(.mediaPlaybackChanged(isPlaying: false))
            store.send(.hoverExited)
        case "ambient":
            store.send(.ambientSettingChanged(enabled: true))
            store.send(.mediaPlaybackChanged(isPlaying: true))
            store.send(.hoverExited)
        case "expanded-media":
            store.send(.selectTab(.home))
        case "expanded-shelf":
            store.send(.selectTab(.shelf))
        case "expanded-mirror":
            store.send(.selectTab(.mirror))
        case "expanded-focus":
            focus.selectPreset(.pomodoro25)
            store.send(.selectTab(.focus))
        case "expanded-tools":
            store.send(.selectTab(.tools))
        case "expanded-tools-picker":
            tools.isShowingKeepAwakePicker = true
            store.send(.selectTab(.tools))
        case "expanded-clipboard":
            store.send(.selectTab(.clipboard))
        case "expanded-calendar":
            liveActivity.applyPayload(title: "NotchFlow Build", subtitle: "Derleniyor...", progress: 0.68, state: .running)
            store.send(.selectTab(.calendar))
        case "peek-battery":
            store.send(.hoverExited)
            store.send(.peekTriggered(.battery(percent: 88, isCharging: true)))
        case "dropzone":
            store.send(.fileDragEntered)
        default:
            break
        }
    }

    private func writeDiagnostics(to path: String) {
        refreshPerformanceMetrics()
        let split = settings.wingSplit
        let diag: [String: Any] = [
            "hasNotchedScreen": currentGeometry != nil,
            "notchWidth": currentGeometry?.notchWidth ?? 0,
            "notchHeight": currentGeometry?.notchHeight ?? 0,
            "expandedWidth": currentGeometry.map { currentExpandedSize(geo: $0).width } ?? 0,
            "leftTabs": split.left.map(\.rawValue),
            "rightTabs": split.right.map(\.rawValue),
            "panelVisible": panel?.isVisible ?? false,
            "panelCanBecomeKey": panel?.canBecomeKey ?? false,
            "panelIgnoresMouseEvents": panel?.ignoresMouseEvents ?? true,
            "activationPolicyAccessory": NSApp.activationPolicy() == .accessory,
            "phase": String(describing: store.state.phase),
            "activeTab": store.state.activeTab.rawValue,
            "isCameraMirrorActive": store.state.isCameraMirrorActive,
            "memoryMB": performance.snapshot.memoryMB,
            "cpuPercent": performance.snapshot.cpuPercent,
            "frontmostBundleID": NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        ]
        if let data = try? JSONSerialization.data(withJSONObject: diag, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }

    private func capturePlainViewSnapshot(_ view: NSView, to path: String) {
        view.layoutSubtreeIfNeeded()
        let bounds = view.bounds
        guard bounds.width > 0, bounds.height > 0,
              let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        view.cacheDisplay(in: bounds, to: rep)
        if let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }

    private func capturePanelSnapshot(to path: String) {
        guard let contentView = panel?.contentView else { return }
        contentView.layoutSubtreeIfNeeded()
        let bounds = contentView.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }

        let scale: CGFloat = 2.0
        let pxW = Int(bounds.width * scale)
        let pxH = Int(bounds.height * scale)

        guard let viewRep = contentView.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        contentView.cacheDisplay(in: bounds, to: viewRep)

        guard let compositeRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pxW,
            pixelsHigh: pxH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return }
        compositeRep.size = bounds.size

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: compositeRep)
        NSColor(calibratedRed: 0.78, green: 0.83, blue: 0.90, alpha: 1.0).setFill()
        bounds.fill()
        if let geo = currentGeometry {
            let menuBarRect = NSRect(x: 0, y: bounds.height - geo.notchHeight, width: bounds.width, height: geo.notchHeight)
            NSColor(calibratedWhite: 0.92, alpha: 0.72).setFill()
            menuBarRect.fill()
            let hwNotch = NSRect(
                x: (bounds.width - geo.notchWidth) / 2.0,
                y: bounds.height - geo.notchHeight,
                width: geo.notchWidth,
                height: geo.notchHeight
            )
            NSColor(calibratedWhite: 0.08, alpha: 0.35).setFill()
            hwNotch.fill()
        }
        viewRep.draw(in: bounds)
        NSGraphicsContext.restoreGraphicsState()

        if let png = compositeRep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }
}
