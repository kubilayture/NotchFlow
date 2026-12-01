import Darwin
import Foundation
import Observation

public struct PerformanceSnapshot: Equatable, Sendable {
    public let memoryMB: Double
    public let cpuPercent: Double
    public let activeModuleCount: Int
    public let isCameraAsleep: Bool
    public let isPointerSamplerAsleep: Bool
    public let uptimeSeconds: TimeInterval
    public let sampledAt: Date

    public init(
        memoryMB: Double,
        cpuPercent: Double,
        activeModuleCount: Int,
        isCameraAsleep: Bool,
        isPointerSamplerAsleep: Bool,
        uptimeSeconds: TimeInterval,
        sampledAt: Date = .now
    ) {
        self.memoryMB = memoryMB
        self.cpuPercent = cpuPercent
        self.activeModuleCount = activeModuleCount
        self.isCameraAsleep = isCameraAsleep
        self.isPointerSamplerAsleep = isPointerSamplerAsleep
        self.uptimeSeconds = uptimeSeconds
        self.sampledAt = sampledAt
    }

    public var batteryHealthLabel: String {
        if cpuPercent < 1.0 && isCameraAsleep {
            return L10n.s("Mükemmel • Ultra Düşük Pil Tüketimi", "Excellent • Ultra-Low Battery Impact")
        }
        if cpuPercent < 5.0 {
            return L10n.s("İyi • Düşük Yük", "Good • Low Load")
        }
        return L10n.s("Aktif İşlem", "Active Load")
    }

    public var formattedMemory: String {
        String(format: "%.1f MB", memoryMB)
    }

    public var formattedCPU: String {
        String(format: "%.2f%%", cpuPercent)
    }
}

/// Zero-background-cost performance & battery telemetry monitor.
/// Reads Mach kernel `task_info` + POSIX `getrusage` strictly ON-DEMAND (never runs a background polling timer).
@MainActor
@Observable
public final class PerformanceMonitor {
    public private(set) var snapshot: PerformanceSnapshot
    private let launchDate = Date()
    private var lastCPUTimeSeconds: Double?
    private var lastSampleDate: Date?

    public init() {
        let initialMem = Self.readResidentMemoryMB()
        self.snapshot = PerformanceSnapshot(
            memoryMB: initialMem,
            cpuPercent: 0.0,
            activeModuleCount: 0,
            isCameraAsleep: true,
            isPointerSamplerAsleep: true,
            uptimeSeconds: 0
        )
        self.lastCPUTimeSeconds = Self.readProcessCPUTimeSeconds()
        self.lastSampleDate = .now
    }

    @discardableResult
    public func sample(
        activeModuleCount: Int,
        isCameraAsleep: Bool,
        isPointerSamplerAsleep: Bool
    ) -> PerformanceSnapshot {
        let now = Date()
        let memMB = Self.readResidentMemoryMB()
        let currentCPU = Self.readProcessCPUTimeSeconds()

        var cpuPct = 0.0
        if let prevCPU = lastCPUTimeSeconds,
           let prevDate = lastSampleDate {
            let wallDelta = now.timeIntervalSince(prevDate)
            if wallDelta > 0.05 {
                let cpuDelta = max(0, currentCPU - prevCPU)
                cpuPct = min(100.0, (cpuDelta / wallDelta) * 100.0)
            }
        }

        lastCPUTimeSeconds = currentCPU
        lastSampleDate = now

        let snap = PerformanceSnapshot(
            memoryMB: memMB,
            cpuPercent: cpuPct,
            activeModuleCount: activeModuleCount,
            isCameraAsleep: isCameraAsleep,
            isPointerSamplerAsleep: isPointerSamplerAsleep,
            uptimeSeconds: now.timeIntervalSince(launchDate),
            sampledAt: now
        )
        snapshot = snap
        return snap
    }

    public static func readResidentMemoryMB() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let result: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return Double(info.resident_size) / (1024.0 * 1024.0)
    }

    public static func readProcessCPUTimeSeconds() -> Double {
        var usage = rusage()
        guard getrusage(RUSAGE_SELF, &usage) == 0 else { return 0 }
        let user = Double(usage.ru_utime.tv_sec) + Double(usage.ru_utime.tv_usec) / 1_000_000.0
        let sys = Double(usage.ru_stime.tv_sec) + Double(usage.ru_stime.tv_usec) / 1_000_000.0
        return user + sys
    }
}
