import Foundation
import IOKit.ps
import Observation

public struct BatteryStatus: Equatable, Sendable {
    public let percent: Int
    public let isCharging: Bool
    public let isPluggedIn: Bool

    public init(percent: Int, isCharging: Bool, isPluggedIn: Bool) {
        self.percent = percent
        self.isCharging = isCharging
        self.isPluggedIn = isPluggedIn
    }
}

/// Event-driven macOS power source monitor using IOKit RunLoop source (0% idle CPU).
@MainActor
@Observable
public final class SystemHUDMonitor: NotchModule {
    public let moduleID = "systemHUD"
    public private(set) var isRunning = false
    public private(set) var batteryStatus: BatteryStatus?

    public var onPowerPluggedChanged: ((BatteryStatus) -> Void)?

    private var runLoopSource: CFRunLoopSource?
    private var lastPluggedIn: Bool?

    public init() {}

    public func start() {
        guard !isRunning else { return }
        isRunning = true

        let initial = Self.readBatteryStatus()
        batteryStatus = initial
        lastPluggedIn = initial?.isPluggedIn

        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOPowerSourceCallbackType = { ctx in
            guard let ctx else { return }
            let monitor = Unmanaged<SystemHUDMonitor>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in
                monitor.handlePowerSourceEvent()
            }
        }

        if let source = IOPSNotificationCreateRunLoopSource(callback, context)?.takeRetainedValue() {
            runLoopSource = source
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
    }

    public func stop() {
        guard isRunning else { return }
        isRunning = false
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = nil
        }
    }

    private func handlePowerSourceEvent() {
        guard let current = Self.readBatteryStatus() else { return }
        let prevPlugged = lastPluggedIn
        batteryStatus = current
        lastPluggedIn = current.isPluggedIn

        if let prevPlugged, prevPlugged != current.isPluggedIn {
            onPowerPluggedChanged?(current)
        }
    }

    public static func readBatteryStatus() -> BatteryStatus? {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return nil
        }

        for item in list {
            guard let desc = IOPSGetPowerSourceDescription(blob, item)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            let type = desc[kIOPSTypeKey] as? String
            guard type == kIOPSInternalBatteryType else { continue }

            let currentCap = desc[kIOPSCurrentCapacityKey] as? Int ?? 0
            let maxCap = max(1, desc[kIOPSMaxCapacityKey] as? Int ?? 100)
            let percent = min(100, max(0, Int((Double(currentCap) / Double(maxCap) * 100.0).rounded())))
            let isCharging = desc[kIOPSIsChargingKey] as? Bool ?? false
            let powerState = desc[kIOPSPowerSourceStateKey] as? String
            let isPlugged = (powerState == kIOPSACPowerValue)
            return BatteryStatus(percent: percent, isCharging: isCharging, isPluggedIn: isPlugged)
        }
        return nil
    }
}

/// Runs user-pinned macOS Shortcuts via `/usr/bin/shortcuts`.
public enum ShortcutsRunner {
    public static func run(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Task.detached(priority: .userInitiated) {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            p.arguments = ["run", trimmed]
            p.standardOutput = Pipe()
            p.standardError = Pipe()
            try? p.run()
        }
    }
}
