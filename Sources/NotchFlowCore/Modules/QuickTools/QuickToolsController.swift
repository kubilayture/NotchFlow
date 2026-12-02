import AppKit
import CoreGraphics
import Darwin
import Foundation
import IOKit.pwr_mgt
import Observation

/// Preset durations for native IOKit Keep Awake assertions.
public enum KeepAwakeDuration: String, CaseIterable, Identifiable, Sendable {
    case min5 = "5m"
    case min10 = "10m"
    case min15 = "15m"
    case min30 = "30m"
    case hour1 = "1h"
    case hour2 = "2h"
    case hour4 = "4h"
    case indefinite = "inf"

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .min5: return L10n.s("5 dk", "5m")
        case .min10: return L10n.s("10 dk", "10m")
        case .min15: return L10n.s("15 dk", "15m")
        case .min30: return L10n.s("30 dk", "30m")
        case .hour1: return L10n.s("1 saat", "1 hour")
        case .hour2: return L10n.s("2 saat", "2 hours")
        case .hour4: return L10n.s("4 saat", "4 hours")
        case .indefinite: return L10n.s("Sınırsız", "Indefinite")
        }
    }

    public var seconds: TimeInterval? {
        switch self {
        case .min5: return 5 * 60
        case .min10: return 10 * 60
        case .min15: return 15 * 60
        case .min30: return 30 * 60
        case .hour1: return 60 * 60
        case .hour2: return 2 * 60 * 60
        case .hour4: return 4 * 60 * 60
        case .indefinite: return nil
        }
    }
}

/// Zero-bloat native macOS system quick actions:
/// - Keep Awake with selectable durations (native IOKit IOPMAssertion + zero-polling auto-release)
/// - Dark / Light Appearance toggle
/// - Interactive Area Screenshot to Clipboard (writes PNG + TIFF directly to NSPasteboard + Smart Clipboard)
/// - Instant Lock Screen
@MainActor
@Observable
public final class QuickToolsController: NotchModule {
    public let moduleID = "quickTools"
    public private(set) var isRunning = false
    public private(set) var isKeepAwakeActive = false
    public private(set) var keepAwakeDuration: KeepAwakeDuration?
    public private(set) var keepAwakeEndDate: Date?
    public var isShowingKeepAwakePicker = false
    public private(set) var isDarkMode = true
    public private(set) var hasScreenRecordingPermission = false

    public var onRequestCollapseBeforeCapture: (() -> Void)?
    public var onStatusBanner: ((String, String) -> Void)?
    public var onScreenshotCaptured: ((Data, Int, Int) -> Void)?

    private var sleepAssertionID: IOPMAssertionID = 0
    private var keepAwakeExpiryWorkItem: DispatchWorkItem?

    public init() {
        refreshAppearance()
        refreshScreenRecordingPermission()
    }

    public func start() {
        isRunning = true
        refreshAppearance()
        refreshScreenRecordingPermission()
    }

    public func stop() {
        isRunning = false
        stopKeepAwake(showBanner: false)
    }

    public func onNotchExpanded() {
        refreshAppearance()
        refreshScreenRecordingPermission()
        checkKeepAwakeExpiry()
    }

    public func onNotchCollapsed() {
        isShowingKeepAwakePicker = false
    }

    public func refreshAppearance() {
        let app: NSApplication? = NSApp
        let best = app?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        isDarkMode = (best ?? .darkAqua) == .darkAqua
    }

    public func refreshScreenRecordingPermission() {
        hasScreenRecordingPermission = CGPreflightScreenCaptureAccess()
    }

    // MARK: - Keep Awake (Duration-based, Zero-Polling)

    public func startKeepAwake(duration: KeepAwakeDuration, now: Date = .now) {
        if !isKeepAwakeActive {
            var id: IOPMAssertionID = 0
            let reason = "NotchFlow Keep Awake (\(duration.shortTitle))" as CFString
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                reason,
                &id
            )
            guard result == kIOReturnSuccess else { return }
            sleepAssertionID = id
            isKeepAwakeActive = true
        }

        keepAwakeExpiryWorkItem?.cancel()
        keepAwakeExpiryWorkItem = nil
        keepAwakeDuration = duration
        isShowingKeepAwakePicker = false

        if let seconds = duration.seconds {
            keepAwakeEndDate = now.addingTimeInterval(seconds)
            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, self.isKeepAwakeActive else { return }
                    self.stopKeepAwake(showBanner: false)
                    self.onStatusBanner?("moon.zzz.fill", L10n.t("Uyanık tutma süresi doldu", "Keep Awake timer ended"))
                }
            }
            keepAwakeExpiryWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
        } else {
            keepAwakeEndDate = nil
        }

        onStatusBanner?("cup.and.saucer.fill", L10n.t("Uyanık Tut: \(duration.shortTitle)", "Keep Awake: \(duration.shortTitle)"))
    }

    public func stopKeepAwake(showBanner: Bool = true) {
        keepAwakeExpiryWorkItem?.cancel()
        keepAwakeExpiryWorkItem = nil
        let wasActive = isKeepAwakeActive
        if isKeepAwakeActive && sleepAssertionID != 0 {
            IOPMAssertionRelease(sleepAssertionID)
            sleepAssertionID = 0
        }
        isKeepAwakeActive = false
        keepAwakeDuration = nil
        keepAwakeEndDate = nil
        isShowingKeepAwakePicker = false
        if showBanner && wasActive {
            onStatusBanner?("moon.zzz.fill", L10n.t("Uyanık Tutma Kapatıldı", "Keep Awake turned off"))
        }
    }

    public func toggleKeepAwake() {
        if isKeepAwakeActive {
            stopKeepAwake()
        } else {
            startKeepAwake(duration: .indefinite)
        }
    }

    public func checkKeepAwakeExpiry(now: Date = .now) {
        guard isKeepAwakeActive, let end = keepAwakeEndDate, end <= now else { return }
        stopKeepAwake(showBanner: false)
        onStatusBanner?("moon.zzz.fill", L10n.t("Uyanık tutma süresi doldu", "Keep Awake timer ended"))
    }

    public func remainingKeepAwakeText(at now: Date = .now) -> String {
        guard isKeepAwakeActive else { return L10n.t("Süre seç", "Choose duration") }
        guard let end = keepAwakeEndDate else { return L10n.t("Sınırsız • Aktif", "Indefinite • Active") }
        let rem = max(0, Int(ceil(end.timeIntervalSince(now))))
        let hours = rem / 3600
        let mins = (rem % 3600) / 60
        let secs = rem % 60
        let suffix = L10n.t("kaldı", "left")
        if hours > 0 {
            return String(format: "%d:%02d:%02d %@", hours, mins, secs, suffix)
        }
        return String(format: "%02d:%02d %@", mins, secs, suffix)
    }

    // MARK: - Dark Mode

    public func toggleDarkMode() {
        let script = "tell application \"System Events\" to tell appearance preferences to set dark mode to not dark mode"
        isDarkMode.toggle()
        Task.detached(priority: .userInitiated) {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", script]
            p.standardOutput = Pipe()
            p.standardError = Pipe()
            try? p.run()
        }
    }

    // MARK: - Interactive Area Screenshot to Clipboard

    public func captureAreaScreenshotToClipboard() {
        onRequestCollapseBeforeCapture?()
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NotchFlow-Shot-\(UUID().uuidString).png")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) { [weak self] in
            Task.detached(priority: .userInitiated) { [weak self] in
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                p.arguments = ["-i", "-t", "png", tempURL.path]
                let errPipe = Pipe()
                p.standardError = errPipe

                do {
                    try p.run()
                    p.waitUntilExit()
                } catch {
                    try? FileManager.default.removeItem(at: tempURL)
                    return
                }

                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                let stderrText = String(data: errData, encoding: .utf8) ?? ""
                let status = p.terminationStatus

                await MainActor.run { [weak self] in
                    guard let self else {
                        try? FileManager.default.removeItem(at: tempURL)
                        return
                    }

                    if let pngData = try? Data(contentsOf: tempURL),
                       !pngData.isEmpty,
                       let image = NSImage(data: pngData) {
                        try? FileManager.default.removeItem(at: tempURL)

                        // Write both PNG and TIFF from our persistent process so Cmd+V works in every macOS app.
                        let pb = NSPasteboard.general
                        pb.clearContents()
                        pb.setData(pngData, forType: .png)
                        if let tiff = image.tiffRepresentation {
                            pb.setData(tiff, forType: .tiff)
                        }

                        var pxW = Int(image.size.width.rounded())
                        var pxH = Int(image.size.height.rounded())
                        if let rep = image.representations.first, rep.pixelsWide > 0, rep.pixelsHigh > 0 {
                            pxW = rep.pixelsWide
                            pxH = rep.pixelsHigh
                        }

                        self.hasScreenRecordingPermission = true
                        self.onScreenshotCaptured?(pngData, pxW, pxH)
                        self.onStatusBanner?("checkmark.circle.fill", L10n.t("Ekran görüntüsü panoya kopyalandı", "Screenshot copied to clipboard"))
                    } else {
                        try? FileManager.default.removeItem(at: tempURL)
                        self.refreshScreenRecordingPermission()
                        let permissionDenied = !self.hasScreenRecordingPermission
                            || stderrText.localizedCaseInsensitiveContains("could not create image")
                            || stderrText.localizedCaseInsensitiveContains("permission")
                        if permissionDenied && (status != 0 || !self.hasScreenRecordingPermission) {
                            self.onStatusBanner?(
                                "exclamationmark.shield.fill",
                                L10n.t("Ekran Kaydı'ndan NotchFlow'u (−) silip yeniden ekleyin", "Remove (−) and re-add NotchFlow in Screen Recording")
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Instant Lock Screen

    public func lockScreen() {
        onRequestCollapseBeforeCapture?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            typealias LockFn = @convention(c) () -> Void
            if let handle = dlopen("/System/Library/PrivateFrameworks/login.framework/login", RTLD_NOW),
               let sym = dlsym(handle, "SACLockScreenImmediate") {
                let fn = unsafeBitCast(sym, to: LockFn.self)
                fn()
                return
            }
            Task.detached(priority: .userInitiated) {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
                p.arguments = ["displaysleepnow"]
                try? p.run()
            }
        }
    }
}
