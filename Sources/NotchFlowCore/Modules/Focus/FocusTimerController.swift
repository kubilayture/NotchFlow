import AppKit
import Foundation
import Observation

public enum FocusPreset: Int, CaseIterable, Sendable, Identifiable {
    case break5 = 5
    case sprint15 = 15
    case pomodoro25 = 25
    case deep45 = 45

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .break5: return L10n.s("5 dk", "5m")
        case .sprint15: return L10n.s("15 dk", "15m")
        case .pomodoro25: return L10n.s("25 dk", "25m")
        case .deep45: return L10n.s("45 dk", "45m")
        }
    }

    public var sessionTitle: String {
        switch self {
        case .break5: return L10n.s("Kısa Mola", "Short Break")
        case .sprint15: return L10n.s("Hızlı Odak", "Quick Sprint")
        case .pomodoro25: return "Pomodoro"
        case .deep45: return L10n.s("Derin Odak", "Deep Focus")
        }
    }

    public var duration: TimeInterval {
        TimeInterval(rawValue * 60)
    }
}

/// Zero-polling Focus / Pomodoro timer:
/// Uses a single one-shot completion DispatchWorkItem while running (0% background CPU),
/// and derives live countdown text mathematically from `endDate`.
@MainActor
@Observable
public final class FocusTimerController {
    public private(set) var selectedPreset: FocusPreset = .pomodoro25
    public private(set) var totalDuration: TimeInterval = FocusPreset.pomodoro25.duration
    public private(set) var remainingOnPause: TimeInterval = FocusPreset.pomodoro25.duration
    public private(set) var endDate: Date?
    public private(set) var isRunning: Bool = false

    public var onRunningStateChanged: ((Bool) -> Void)?
    public var onCompleted: ((String) -> Void)?

    private var completionWorkItem: DispatchWorkItem?

    public init() {}

    public func remainingTime(at now: Date = .now) -> TimeInterval {
        if isRunning, let endDate {
            return max(0, endDate.timeIntervalSince(now))
        }
        return max(0, remainingOnPause)
    }

    public func progress(at now: Date = .now) -> Double {
        guard totalDuration > 0 else { return 0 }
        let rem = remainingTime(at: now)
        return min(1, max(0, 1.0 - (rem / totalDuration)))
    }

    public func formattedRemaining(at now: Date = .now) -> String {
        let totalSeconds = Int(ceil(remainingTime(at: now)))
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    public func selectPreset(_ preset: FocusPreset) {
        stopWorkItem()
        let wasRunning = isRunning
        selectedPreset = preset
        totalDuration = preset.duration
        remainingOnPause = preset.duration
        endDate = nil
        isRunning = false
        if wasRunning {
            onRunningStateChanged?(false)
        }
    }

    public func toggleStartPause(now: Date = .now) {
        if isRunning {
            pause(now: now)
        } else {
            start(now: now)
        }
    }

    public func start(now: Date = .now) {
        guard !isRunning else { return }
        if remainingOnPause <= 1 {
            remainingOnPause = totalDuration
        }
        let targetEnd = now.addingTimeInterval(remainingOnPause)
        endDate = targetEnd
        isRunning = true
        scheduleCompletion(after: remainingOnPause)
        onRunningStateChanged?(true)
    }

    public func pause(now: Date = .now) {
        guard isRunning else { return }
        remainingOnPause = remainingTime(at: now)
        endDate = nil
        isRunning = false
        stopWorkItem()
        onRunningStateChanged?(false)
    }

    public func reset() {
        let wasRunning = isRunning
        stopWorkItem()
        isRunning = false
        endDate = nil
        remainingOnPause = totalDuration
        if wasRunning {
            onRunningStateChanged?(false)
        }
    }

    public func addMinutes(_ minutes: Int, now: Date = .now) {
        let delta = TimeInterval(minutes * 60)
        totalDuration += delta
        if isRunning, let currentEnd = endDate {
            let newEnd = currentEnd.addingTimeInterval(delta)
            endDate = newEnd
            scheduleCompletion(after: max(1, newEnd.timeIntervalSince(now)))
        } else {
            remainingOnPause += delta
        }
    }

    private func scheduleCompletion(after delay: TimeInterval) {
        stopWorkItem()
        let item = DispatchWorkItem { [weak self] in
            self?.handleFinished()
        }
        completionWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.1, delay), execute: item)
    }

    private func handleFinished() {
        isRunning = false
        endDate = nil
        remainingOnPause = 0
        completionWorkItem = nil
        NSSound(named: NSSound.Name("Glass"))?.play()
        onRunningStateChanged?(false)
        onCompleted?(selectedPreset.sessionTitle)
    }

    private func stopWorkItem() {
        completionWorkItem?.cancel()
        completionWorkItem = nil
    }
}
