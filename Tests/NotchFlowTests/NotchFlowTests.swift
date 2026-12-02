import CoreGraphics
import Foundation
import Testing
@testable import NotchFlowCore

// MARK: - Screen & Notch Geometry Tests (AT-01, AT-02)

@Suite("Screen & Notch Geometry")
struct ScreenGeometryTests {
    @Test("Detects built-in MacBook notch accurately and ignores external monitors")
    func detectsBuiltInNotch() {
        let external = ScreenDescriptor(
            id: 1,
            name: "Studio Display",
            frame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
            safeAreaTop: 0,
            auxLeftWidth: 0,
            auxRightWidth: 0,
            isBuiltIn: false
        )
        let macBook = ScreenDescriptor(
            id: 2,
            name: "Built-in Retina Display",
            frame: CGRect(x: 2560, y: 0, width: 1512, height: 982),
            safeAreaTop: 32,
            auxLeftWidth: 654,
            auxRightWidth: 654,
            isBuiltIn: true
        )

        let geometry = ScreenNotchDetector.detectNotch(from: [external, macBook])
        #expect(geometry != nil)
        #expect(geometry?.screenID == 2)
        #expect(geometry?.notchWidth == 204)
        #expect(geometry?.notchHeight == 32)
        #expect(geometry?.notchRect.maxY == CGFloat(982))
        #expect(geometry?.notchRect.midX == CGFloat(2560 + 756))
    }

    @Test("Returns nil when only non-notched external monitors are connected (AT-02)")
    func returnsNilWithoutNotchedScreen() {
        let external = ScreenDescriptor(
            id: 10,
            name: "LG UltraFine",
            frame: CGRect(x: 0, y: 0, width: 3840, height: 2160),
            safeAreaTop: 0,
            auxLeftWidth: 0,
            auxRightWidth: 0,
            isBuiltIn: false
        )
        #expect(ScreenNotchDetector.detectNotch(from: [external]) == nil)
        #expect(ScreenNotchDetector.detectNotch(from: []) == nil)
    }

    @Test("Centers expanded panel horizontally on the physical notch flush to top edge")
    func centersExpandedRectOnNotch() {
        let macBook = ScreenDescriptor(
            id: 2,
            name: "Built-in Retina Display",
            frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
            safeAreaTop: 32,
            auxLeftWidth: 656,
            auxRightWidth: 656,
            isBuiltIn: true
        )
        let geo = ScreenNotchDetector.detectNotch(from: [macBook])!
        let expanded = geo.topCenteredRect(size: CGSize(width: 620, height: 194))
        #expect(expanded.maxY == 982)
        #expect(expanded.midX == geo.notchRect.midX)
    }
}

// MARK: - Hover Physics Tests (AT-03)

@Suite("Hover Physics & Accidental Trigger Prevention")
struct HoverPhysicsTests {
    let notchRect = CGRect(x: 656, y: 950, width: 200, height: 32)
    let physics = HoverPhysics(openDelay: 0.16, fullScreenOpenDelay: 0.25, closeDelay: 0.22, expandedPadding: 14)

    @Test("Triggers strictly inside physical notch width and ignores adjacent menu bar icons")
    func strictNotchWidthTrigger() {
        let insideNotch = CGPoint(x: 756, y: 966)
        let leftMenuBar = CGPoint(x: 620, y: 966)
        let rightMenuBar = CGPoint(x: 890, y: 966)
        let belowNotch = CGPoint(x: 756, y: 930)

        #expect(physics.isInNotchTrigger(point: insideNotch, notchRect: notchRect, isFullScreenFrontmost: false, fullScreenProtection: true))
        #expect(!physics.isInNotchTrigger(point: leftMenuBar, notchRect: notchRect, isFullScreenFrontmost: false, fullScreenProtection: true))
        #expect(!physics.isInNotchTrigger(point: rightMenuBar, notchRect: notchRect, isFullScreenFrontmost: false, fullScreenProtection: true))
        #expect(!physics.isInNotchTrigger(point: belowNotch, notchRect: notchRect, isFullScreenFrontmost: false, fullScreenProtection: true))
    }

    @Test("Full-screen video protection requires deliberate top 3pt bezel push and longer delay")
    func fullScreenProtection() {
        let midNotch = CGPoint(x: 756, y: 965)
        let topEdge = CGPoint(x: 756, y: 981)

        #expect(!physics.isInNotchTrigger(point: midNotch, notchRect: notchRect, isFullScreenFrontmost: true, fullScreenProtection: true))
        #expect(physics.isInNotchTrigger(point: topEdge, notchRect: notchRect, isFullScreenFrontmost: true, fullScreenProtection: true))
        #expect(physics.effectiveOpenDelay(isFullScreenFrontmost: true, fullScreenProtection: true) == 0.25)
        #expect(physics.effectiveOpenDelay(isFullScreenFrontmost: false, fullScreenProtection: true) == 0.16)
    }

    @Test("Expanded safe zone preserves 14pt hysteresis margin around panel")
    func expandedSafeZoneMargin() {
        let expandedRect = CGRect(x: 446, y: 788, width: 620, height: 194)
        let slightlyOutsideBottom = CGPoint(x: 756, y: 778) // 10pt below bottom -> still safe
        let farOutsideBottom = CGPoint(x: 756, y: 760)      // 28pt below bottom -> collapses

        #expect(physics.isInExpandedSafeZone(point: slightlyOutsideBottom, expandedRect: expandedRect))
        #expect(!physics.isInExpandedSafeZone(point: farOutsideBottom, expandedRect: expandedRect))
    }

    @Test("Detects menu bar flanking zones left and right of physical notch so menu items are never blocked")
    func menuBarFlankDetection() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let chromeTabMenu = CGPoint(x: 610, y: 966)     // Left of notch ("Sekme" / "Tab")
        let chromeWindowMenu = CGPoint(x: 900, y: 966)  // Right of notch ("Pencere" / "Window")
        let onNotch = CGPoint(x: 756, y: 966)
        let inAppCanvas = CGPoint(x: 610, y: 800)

        #expect(physics.isInMenuBarFlank(point: chromeTabMenu, notchRect: notchRect, screenFrame: screen))
        #expect(physics.isInMenuBarFlank(point: chromeWindowMenu, notchRect: notchRect, screenFrame: screen))
        #expect(!physics.isInMenuBarFlank(point: onNotch, notchRect: notchRect, screenFrame: screen))
        #expect(!physics.isInMenuBarFlank(point: inAppCanvas, notchRect: notchRect, screenFrame: screen))
    }
}

// MARK: - State Machine & Camera Privacy Invariant Tests (AT-06)

final class MockCaptureSession: CameraSessionControlling, @unchecked Sendable {
    var isRunning: Bool = false
    var startCount = 0
    var stopCount = 0

    func start() {
        isRunning = true
        startCount += 1
    }

    func stop() {
        isRunning = false
        stopCount += 1
    }
}

@Suite("State Machine & Strict Camera Lifecycle")
struct StateMachineAndCameraTests {
    @Test("Ambient pill activates only when media plays and setting enabled")
    func ambientMediaTransitions() {
        var state = NotchState(hasNotchedScreen: true, phase: .idle, isMediaPlaying: false, showAmbientPill: true)
        NotchStateReducer.reduce(&state, event: .mediaPlaybackChanged(isPlaying: true))
        #expect(state.phase == .ambient)

        NotchStateReducer.reduce(&state, event: .ambientSettingChanged(enabled: false))
        #expect(state.phase == .idle)

        NotchStateReducer.reduce(&state, event: .ambientSettingChanged(enabled: true))
        #expect(state.phase == .ambient)

        // Hovering macOS menu bar retracts ambient pill immediately and restores cleanly on exit
        NotchStateReducer.reduce(&state, event: .menuBarHoverChanged(isHoveringMenuBar: true))
        #expect(state.phase == .idle)
        NotchStateReducer.reduce(&state, event: .menuBarHoverChanged(isHoveringMenuBar: false))
        #expect(state.phase == .ambient)
    }

    @Test("Peek HUD never interrupts expanded panel")
    func peekDoesNotInterruptExpanded() {
        var state = NotchState(hasNotchedScreen: true, phase: .expanded)
        NotchStateReducer.reduce(&state, event: .peekTriggered(.volume(level: 0.6, muted: false)))
        #expect(state.phase == .expanded)
    }

    @Test("Camera capture starts ONLY on expanded Mirror tab and stops immediately on close or tab switch (AT-06)")
    @MainActor
    func strictCameraPrivacyLifecycle() {
        let mockSession = MockCaptureSession()
        let camera = CameraMirrorController(customSessionFactory: { mockSession })
        let store = NotchStore(initialState: NotchState(hasNotchedScreen: true, phase: .idle))
        store.onCameraActiveChanged = { active in
            if active { camera.activate() } else { camera.deactivate() }
        }

        store.send(.hoverEntered)
        #expect(store.state.phase == .expanded)
        #expect(mockSession.isRunning == false)
        #expect(mockSession.startCount == 0)

        store.send(.selectTab(.mirror))
        #expect(store.state.isCameraMirrorActive == true)
        #expect(mockSession.isRunning == true)
        #expect(mockSession.startCount == 1)

        store.send(.selectTab(.shelf))
        #expect(store.state.isCameraMirrorActive == false)
        #expect(mockSession.isRunning == false)
        #expect(mockSession.stopCount == 1)

        store.send(.selectTab(.mirror))
        #expect(mockSession.isRunning == true)
        store.send(.hoverExited)
        #expect(mockSession.isRunning == false)
        #expect(store.state.activeTab == .home)
        #expect(store.state.phase == .idle)
    }

    @Test("File drag opens DropZone and dropping transitions to expanded Shelf")
    func fileDropWorkflow() {
        var state = NotchState(hasNotchedScreen: true, phase: .idle)
        NotchStateReducer.reduce(&state, event: .fileDragEntered)
        #expect(state.phase == .dropZone)

        NotchStateReducer.reduce(&state, event: .fileDropped)
        #expect(state.phase == .expanded)
        #expect(state.activeTab == .shelf)
    }
}

// MARK: - Modules Tests (Calendar, Media, Shelf)

@Suite("Modules Logic")
struct ModulesLogicTests {
    @Test("Meeting link parser extracts Zoom, Google Meet, and Teams URLs")
    func meetingLinkExtraction() {
        let meet = MeetingLinkParser.extractMeetingURL(from: [nil, "Toplantı linki: https://meet.google.com/xyz-abcd-efg"])
        #expect(meet?.host == "meet.google.com")

        let zoom = MeetingLinkParser.extractMeetingURL(from: ["https://us02web.zoom.us/j/123456789"])
        #expect(zoom?.host == "us02web.zoom.us")

        let teams = MeetingLinkParser.extractMeetingURL(from: ["Join: https://teams.microsoft.com/l/meetup-join/19%3ameeting"])
        #expect(teams?.host == "teams.microsoft.com")

        let random = MeetingLinkParser.extractMeetingURL(from: ["https://example.com/docs"])
        #expect(random == nil)
    }

    @Test("MediaTrack computes elapsed playback smoothly without polling")
    func mediaElapsedPositionMath() {
        let t0 = Date(timeIntervalSince1970: 1000)
        let playing = MediaTrack(
            title: "Track",
            artist: "Artist",
            duration: 200,
            elapsedTime: 50,
            elapsedTimestamp: t0,
            isPlaying: true
        )
        #expect(playing.currentElapsedTime(at: t0.addingTimeInterval(25)) == 75)
        #expect(playing.currentElapsedTime(at: t0.addingTimeInterval(500)) == 200) // clamped

        var paused = playing
        paused.isPlaying = false
        #expect(paused.currentElapsedTime(at: t0.addingTimeInterval(40)) == 50)
    }

    @Test("FileShelfStore deduplicates URLs and enforces 12-item tidy cap")
    @MainActor
    func fileShelfDeduplicationAndCap() {
        let shelf = FileShelfStore()
        let urlA = URL(fileURLWithPath: "/tmp/a.txt")
        shelf.add(urls: [urlA, urlA])
        #expect(shelf.items.count == 1)

        let many = (0..<15).map { URL(fileURLWithPath: "/tmp/file-\($0).txt") }
        shelf.add(urls: many)
        #expect(shelf.items.count == 12)
        shelf.clearAll()
        #expect(shelf.items.isEmpty)
    }
}

// MARK: - Liquid Magnetic Elastic Deformation Tests

@Suite("Liquid Elastic Cursor Deformation")
struct LiquidPhysicsTests {
    @Test("Bottom-left hover stretches bottom-left corner outward/downward with volume-conserving counter-pull")
    func bottomLeftStretch() {
        let def = LiquidPhysics.deformation(nx: -0.95, ny: 0.95, outsideDistance: 0, phase: .expanded)
        #expect(def.leftPullX < -5.0)
        #expect(def.leftPullY > 7.0)
        #expect(def.leftBulge > 3.0)
        #expect(def.rightPullY < 0) // volume conservation
        #expect(def.glowIntensity > 0.8)
    }

    @Test("Bottom-right hover mirrors stretch to bottom-right corner")
    func bottomRightStretch() {
        let def = LiquidPhysics.deformation(nx: 0.95, ny: 0.95, outsideDistance: 0, phase: .expanded)
        #expect(def.rightPullX > 5.0)
        #expect(def.rightPullY > 7.0)
        #expect(def.rightBulge > 3.0)
        #expect(def.leftPullY < 0)
    }

    @Test("Top tab bar hover stays vertically damped so navigation tabs never wobble")
    func topTabBarCalm() {
        let def = LiquidPhysics.deformation(nx: -0.8, ny: 0.10, outsideDistance: 0, phase: .expanded)
        #expect(def.leftPullX == 0)
        #expect(def.leftPullY == 0)
        #expect(def.rightPullY == 0)
    }

    @Test("Pointer beyond 48pt magnetic halo resets completely to zero for 0% idle CPU")
    func outsideHaloZero() {
        let def = LiquidPhysics.deformation(nx: -1.0, ny: 1.0, outsideDistance: 60, phase: .expanded)
        #expect(def == .zero)
    }

    @Test("Unified expanded width keeps header icons fixed and safely outside physical notch on Air & Pro")
    @MainActor
    func unifiedWidthAndNotchClearance() {
        let split = AppSettings.splitTabsAcrossWings([.home, .shelf, .mirror, .calendar])
        let widths = NotchTab.allCases.map {
            NotchDimensions.expandedSize(for: $0, headerHeight: 34, notchWidth: 179, leftTabs: split.left, rightTabs: split.right).width
        }
        #expect(Set(widths).count == 1)
        #expect(NotchDimensions.headerWingWidth(notchWidth: 179, leftTabs: split.left, rightTabs: split.right) >= 100)
        #expect(NotchDimensions.headerWingWidth(notchWidth: 204, leftTabs: split.left, rightTabs: split.right) >= 100)
    }

    @Test("Compact idle and ambient pills stay strictly undistorted while tracking hover rim glow")
    func compactPhasesUndistorted() {
        let ambLeft = LiquidPhysics.deformation(nx: -0.95, ny: 0.95, outsideDistance: 0, phase: .ambient)
        #expect(ambLeft.leftPullX == 0 && ambLeft.leftPullY == 0 && ambLeft.rightPullX == 0 && ambLeft.rightPullY == 0)
        #expect(ambLeft.bottomSag == 0 && ambLeft.leftBulge == 0 && ambLeft.rightBulge == 0)
        #expect(ambLeft.glowIntensity == 1.0)
        #expect(ambLeft.cursorUnitX < 0.15)

        let idleRight = LiquidPhysics.deformation(nx: 0.95, ny: 0.95, outsideDistance: 0, phase: .idle)
        #expect(idleRight.leftPullX == 0 && idleRight.rightPullX == 0 && idleRight.bottomSag == 0)
        #expect(idleRight.glowIntensity == 1.0)
        #expect(idleRight.cursorUnitX > 0.85)
    }

    @Test("ElasticityPreset.off disables geometric deformation while preserving rim tracking")
    func elasticityOffPreset() {
        let def = LiquidPhysics.deformation(
            nx: -0.95,
            ny: 0.95,
            outsideDistance: 0,
            phase: .expanded,
            intensityMultiplier: ElasticityPreset.off.multiplier
        )
        #expect(def.leftPullX == 0 && def.leftPullY == 0 && def.rightPullX == 0 && def.rightPullY == 0 && def.bottomSag == 0)
    }
}

// MARK: - New Modules & Customization Engine Tests

@Suite("Customization & Extended Modules")
struct ExtendedModulesTests {
    @Test("Balanced wing splitter distributes icons evenly across left and right wings keeping width compact")
    @MainActor
    func balancedWingSplitting() {
        let split4 = AppSettings.splitTabsAcrossWings([.home, .shelf, .mirror, .calendar])
        #expect(split4.left == [.home, .shelf])
        #expect(split4.right == [.mirror, .calendar])

        let split7 = AppSettings.splitTabsAcrossWings(NotchTab.allCases)
        #expect(split7.left.count == 4)
        #expect(split7.right.count == 3) // + 1 settings gear = 4 vs 4 visual symmetry!

        // All 7 tabs stay super compact (~530pt max) instead of bloating to 650+pt
        let w7 = NotchDimensions.expandedWidth(notchWidth: 179, leftTabs: split7.left, rightTabs: split7.right)
        #expect(w7 <= 550)
    }

    @Test("PerformanceMonitor samples positive resident memory and healthy idle rating")
    @MainActor
    func performanceMonitorSampling() {
        let mon = PerformanceMonitor()
        let snap = mon.sample(activeModuleCount: 6, isCameraAsleep: true, isPointerSamplerAsleep: true)
        #expect(snap.memoryMB > 1.0)
        #expect(snap.activeModuleCount == 6)
        #expect(snap.isCameraAsleep == true)
    }

    @Test("FocusTimer computes remaining time & progress accurately without polling")
    @MainActor
    func focusTimerMath() {
        let focus = FocusTimerController()
        let t0 = Date(timeIntervalSince1970: 10_000)
        focus.selectPreset(.pomodoro25)
        focus.start(now: t0)
        #expect(focus.isRunning)
        #expect(focus.formattedRemaining(at: t0.addingTimeInterval(600)) == "15:00")
        #expect(abs(focus.progress(at: t0.addingTimeInterval(750)) - 0.5) < 0.01)

        focus.pause(now: t0.addingTimeInterval(600))
        #expect(!focus.isRunning)
        #expect(focus.formattedRemaining(at: t0.addingTimeInterval(999)) == "15:00")
        focus.addMinutes(5, now: t0.addingTimeInterval(600))
        #expect(focus.formattedRemaining(at: t0.addingTimeInterval(600)) == "20:00")
        focus.reset()
    }

    @Test("ClipboardAnalyzer classifies Hex colors, URLs, plain text and generates on-device QR")
    func clipboardAnalyzerAndQR() {
        if case .hexColor(let hex, _, _, _, let rgb) = ClipboardAnalyzer.classify("#3b82f6") {
            #expect(hex == "#3B82F6")
            #expect(rgb == "rgb(59, 130, 246)")
        } else {
            Issue.record("Expected hex color classification")
        }

        if case .url(let url) = ClipboardAnalyzer.classify("https://github.com/notchflow/notchflow") {
            #expect(url.host == "github.com")
        } else {
            Issue.record("Expected URL classification")
        }

        #expect(ClipboardAnalyzer.classify("hello world") == .text)
        #expect(QRCodeGenerator.generate(for: "https://example.com", dimension: 96) != nil)
    }

    @Test("MagicShelfProcessor detects supported image formats for Vision BG removal")
    func magicShelfImageDetection() {
        #expect(MagicShelfProcessor.isImageFile(URL(fileURLWithPath: "/tmp/photo.HEIC")))
        #expect(MagicShelfProcessor.isImageFile(URL(fileURLWithPath: "/tmp/avatar.png")))
        #expect(!MagicShelfProcessor.isImageFile(URL(fileURLWithPath: "/tmp/report.pdf")))
    }

    @Test("LiveActivityController transitions cleanly between running, success peek, and clear")
    @MainActor
    func liveActivityLifecycle() {
        let live = LiveActivityController()
        var finishedTitle: String?
        var finishedSuccess: Bool?
        live.onFinishedPeek = { t, ok in
            finishedTitle = t
            finishedSuccess = ok
        }

        live.applyPayload(title: "Swift Build", subtitle: "Derleniyor", progress: 0.7, state: .running)
        #expect(live.currentActivity?.title == "Swift Build")
        #expect(live.currentActivity?.progress == 0.7)

        live.applyPayload(title: "Swift Build", state: .success)
        #expect(live.currentActivity == nil)
        #expect(finishedTitle == "Swift Build")
        #expect(finishedSuccess == true)
    }

    @Test("KeepAwakeDuration covers 5/10/15/30 min, 1/2/4 hours, and indefinite in two balanced 4-item rows")
    @MainActor
    func keepAwakeDurationAndExpiry() {
        L10n.setLanguage(.turkish)
        #expect(KeepAwakeDuration.allCases.count == 8)
        #expect(KeepAwakeDuration.allCases.map(\.shortTitle) == ["5 dk", "10 dk", "15 dk", "30 dk", "1 saat", "2 saat", "4 saat", "Sınırsız"])
        #expect(KeepAwakeDuration.min15.seconds == 900)
        #expect(KeepAwakeDuration.hour2.seconds == 7200)
        #expect(KeepAwakeDuration.hour4.seconds == 14400)
        #expect(KeepAwakeDuration.indefinite.seconds == nil)

        let tools = QuickToolsController()
        let t0 = Date(timeIntervalSince1970: 50_000)
        tools.startKeepAwake(duration: .min15, now: t0)
        #expect(tools.isKeepAwakeActive)
        #expect(tools.keepAwakeDuration == .min15)
        #expect(tools.remainingKeepAwakeText(at: t0.addingTimeInterval(300)) == "10:00 kaldı")

        tools.checkKeepAwakeExpiry(now: t0.addingTimeInterval(901))
        #expect(!tools.isKeepAwakeActive)
        #expect(tools.remainingKeepAwakeText() == "Süre seç")
    }

    @Test("Bilingual L10n switches all UI labels cleanly between Turkish and English")
    @MainActor
    func bilingualTurkishAndEnglishSupport() {
        defer { L10n.setLanguage(.system) }

        L10n.setLanguage(.turkish)
        #expect(NotchTab.home.title == "Medya")
        #expect(NotchTab.shelf.title == "Akıllı Raf")
        #expect(NotchTab.tools.title == "Araçlar")
        #expect(FocusPreset.deep45.sessionTitle == "Derin Odak")
        #expect(KeepAwakeDuration.indefinite.shortTitle == "Sınırsız")
        #expect(ElasticityPreset.balanced.title == "Dengeli")
        #expect(RimGlowStyle.pureWhite.title == "Saf Beyaz")

        L10n.setLanguage(.english)
        #expect(NotchTab.home.title == "Media")
        #expect(NotchTab.shelf.title == "Smart Shelf")
        #expect(NotchTab.tools.title == "Tools")
        #expect(FocusPreset.deep45.sessionTitle == "Deep Focus")
        #expect(KeepAwakeDuration.indefinite.shortTitle == "Indefinite")
        #expect(ElasticityPreset.balanced.title == "Balanced")
        #expect(RimGlowStyle.pureWhite.title == "Pure White")
        #expect(KeepAwakeDuration.allCases.map(\.shortTitle) == ["5m", "10m", "15m", "30m", "1 hour", "2 hours", "4 hours", "Indefinite"])
    }

    @Test("ClipboardController stores and deduplicates captured screenshot PNGs in RAM")
    @MainActor
    func clipboardScreenshotSupport() {
        let clip = ClipboardController()
        let fakePNG = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x01, 0x02])
        clip.pushImage(pngData: fakePNG, width: 1280, height: 720, syncChangeCount: false)
        clip.pushImage(pngData: fakePNG, width: 1280, height: 720, syncChangeCount: false)
        #expect(clip.entries.count == 1)
        if case .image(let data, let w, let h) = clip.entries.first?.kind {
            #expect(data == fakePNG)
            #expect(w == 1280 && h == 720)
        } else {
            Issue.record("Expected image clipboard entry")
        }
    }
}
