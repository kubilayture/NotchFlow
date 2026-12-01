import AppKit
import EventKit
import Foundation
import Observation

public struct CalendarEventItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let startDate: Date
    public let endDate: Date
    public let meetingURL: URL?
    public let isAllDay: Bool

    public init(
        id: String,
        title: String,
        startDate: Date,
        endDate: Date,
        meetingURL: URL? = nil,
        isAllDay: Bool = false
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.meetingURL = meetingURL
        self.isAllDay = isAllDay
    }

    public func timeBadge(now: Date = .now) -> String {
        if isAllDay { return L10n.s("Tüm gün", "All day") }
        let minutes = Int(startDate.timeIntervalSince(now) / 60.0)
        if minutes <= 0 && endDate > now {
            return L10n.s("Şimdi", "Now")
        }
        if minutes < 60 {
            let m = max(1, minutes)
            return L10n.s("\(m) dk", "\(m)m")
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: startDate)
    }
}

/// Extracts supported video conference join links (Zoom, Google Meet, Microsoft Teams, Webex, Slack Huddle).
public enum MeetingLinkParser {
    private static let supportedHosts = [
        "zoom.us",
        "meet.google.com",
        "teams.microsoft.com",
        "teams.live.com",
        "webex.com",
        "app.slack.com"
    ]

    public static func extractMeetingURL(from texts: [String?]) -> URL? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return nil
        }

        for case let text? in texts where !text.isEmpty {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            let matches = detector.matches(in: text, options: [], range: range)
            for match in matches {
                guard let url = match.url,
                      let host = url.host?.lowercased() else { continue }
                if supportedHosts.contains(where: { host == $0 || host.hasSuffix(".\($0)") }) {
                    return url
                }
            }
        }
        return nil
    }
}

public enum CalendarAccessStatus: Equatable, Sendable {
    case notDetermined
    case authorized
    case denied
}

/// Event-driven EventKit calendar provider (zero polling).
@MainActor
@Observable
public final class CalendarService: NotchModule {
    public let moduleID = "calendar"
    public private(set) var isRunning = false
    public private(set) var accessStatus: CalendarAccessStatus = .notDetermined
    public private(set) var upcomingEvents: [CalendarEventItem] = []

    private let store = EKEventStore()
    private var changeObserver: NSObjectProtocol?
    private var isPreviewMode = false

    public init() {}

    public var nextEvent: CalendarEventItem? {
        upcomingEvents.first
    }

    public func start() {
        guard !isRunning else { return }
        isRunning = true
        syncAuthorizationStatus()

        if accessStatus == .authorized {
            refreshEvents()
            observeStoreChanges()
        }
    }

    public func stop() {
        isRunning = false
        if let obs = changeObserver {
            NotificationCenter.default.removeObserver(obs)
            changeObserver = nil
        }
    }

    public func onNotchExpanded() {
        guard isRunning, accessStatus == .authorized, !isPreviewMode else { return }
        refreshEvents()
    }

    public func requestAccess() {
        store.requestFullAccessToEvents { [weak self] granted, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.accessStatus = granted ? .authorized : .denied
                if granted {
                    self.refreshEvents()
                    self.observeStoreChanges()
                }
            }
        }
    }

    public func joinMeeting(_ event: CalendarEventItem) {
        guard let url = event.meetingURL else { return }
        NSWorkspace.shared.open(url)
    }

    public func injectPreviewEvents(_ events: [CalendarEventItem]) {
        isPreviewMode = true
        accessStatus = .authorized
        upcomingEvents = events
    }

    private func syncAuthorizationStatus() {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess, .authorized:
            accessStatus = .authorized
        case .notDetermined:
            accessStatus = .notDetermined
        case .denied, .restricted, .writeOnly:
            accessStatus = .denied
        @unknown default:
            accessStatus = .denied
        }
    }

    private func observeStoreChanges() {
        guard changeObserver == nil else { return }
        changeObserver = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshEvents()
            }
        }
    }

    public func refreshEvents() {
        let now = Date()
        let endOfDay = Calendar.current.date(byAdding: .hour, value: 24, to: now) ?? now.addingTimeInterval(86400)
        let predicate = store.predicateForEvents(withStart: now.addingTimeInterval(-900), end: endOfDay, calendars: nil)
        let rawEvents = store.events(matching: predicate)
            .filter { $0.endDate > now }
            .sorted { $0.startDate < $1.startDate }

        upcomingEvents = rawEvents.prefix(4).map { ev in
            let meetingURL = MeetingLinkParser.extractMeetingURL(from: [
                ev.url?.absoluteString,
                ev.location,
                ev.notes
            ])
            return CalendarEventItem(
                id: ev.eventIdentifier ?? UUID().uuidString,
                title: ev.title ?? L10n.t("Etkinlik", "Event"),
                startDate: ev.startDate,
                endDate: ev.endDate,
                meetingURL: meetingURL,
                isAllDay: ev.isAllDay
            )
        }
    }
}
