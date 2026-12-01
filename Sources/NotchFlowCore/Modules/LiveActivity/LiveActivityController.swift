import Foundation
import Observation

public enum LiveActivityState: String, Sendable, Equatable {
    case running
    case success
    case error
    case clear
}

public struct LiveActivityItem: Equatable, Sendable {
    public let title: String
    public let subtitle: String
    public let progress: Double? // 0.0 ... 1.0 (nil = indeterminate)
    public let state: LiveActivityState
    public let iconName: String
    public let updatedAt: Date

    public init(
        title: String,
        subtitle: String = "",
        progress: Double? = nil,
        state: LiveActivityState = .running,
        iconName: String = "hammer.fill",
        updatedAt: Date = .now
    ) {
        self.title = title
        self.subtitle = subtitle
        self.progress = progress.map { min(1, max(0, $0)) }
        self.state = state
        self.iconName = iconName
        self.updatedAt = updatedAt
    }
}

/// Pure, event-driven Live Activity IPC controller powered by `DistributedNotificationCenter`.
/// Zero open TCP sockets, zero background polling (`0.0%` idle CPU).
/// Any terminal build, download, or AI agent can push updates via `./Scripts/notchflow-live.sh`.
@MainActor
@Observable
public final class LiveActivityController: NotchModule {
    public static let notificationName = NSNotification.Name("dev.notchflow.liveActivity")

    public let moduleID = "liveActivity"
    public private(set) var isRunning = false
    public private(set) var currentActivity: LiveActivityItem?

    public var onActiveStateChanged: ((Bool) -> Void)?
    public var onFinishedPeek: ((String, Bool) -> Void)?

    private var observer: NSObjectProtocol?

    public init() {}

    public func start() {
        guard !isRunning else { return }
        isRunning = true

        observer = DistributedNotificationCenter.default().addObserver(
            forName: Self.notificationName,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let info = notification.userInfo
            let title = (info?["title"] as? String) ?? ""
            let subtitle = (info?["subtitle"] as? String) ?? ""
            let progressVal: Double? = {
                if let d = info?["progress"] as? Double { return d }
                if let s = info?["progress"] as? String, let d = Double(s) { return d }
                return nil
            }()
            let stateRaw = (info?["state"] as? String) ?? "running"
            let icon = (info?["icon"] as? String) ?? "hammer.fill"

            Task { @MainActor [weak self] in
                self?.applyPayload(
                    title: title,
                    subtitle: subtitle,
                    progress: progressVal,
                    state: LiveActivityState(rawValue: stateRaw) ?? .running,
                    icon: icon
                )
            }
        }
    }

    public func stop() {
        guard isRunning else { return }
        isRunning = false
        if let obs = observer {
            DistributedNotificationCenter.default().removeObserver(obs)
            observer = nil
        }
        clear()
    }

    public func applyPayload(
        title: String,
        subtitle: String = "",
        progress: Double? = nil,
        state: LiveActivityState = .running,
        icon: String = "hammer.fill"
    ) {
        switch state {
        case .clear:
            clear()
        case .running:
            let wasActive = currentActivity != nil
            currentActivity = LiveActivityItem(
                title: title.isEmpty ? L10n.t("İşlem Sürüyor", "Task Running") : title,
                subtitle: subtitle,
                progress: progress,
                state: .running,
                iconName: icon
            )
            if !wasActive {
                onActiveStateChanged?(true)
            }
        case .success, .error:
            let wasActive = currentActivity != nil
            currentActivity = nil
            if wasActive {
                onActiveStateChanged?(false)
            }
            onFinishedPeek?(title.isEmpty ? L10n.t("İşlem", "Task") : title, state == .success)
        }
    }

    public func clear() {
        let wasActive = currentActivity != nil
        currentActivity = nil
        if wasActive {
            onActiveStateChanged?(false)
        }
    }
}
