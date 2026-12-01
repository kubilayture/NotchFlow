import SwiftUI

/// Dedicated compact Calendar, Live Activity & Shortcuts view aligned with NotchTheme tokens.
public struct CalendarView: View {
    public let calendar: CalendarService
    public let liveActivity: LiveActivityController
    public let settings: AppSettings

    public init(
        calendar: CalendarService,
        liveActivity: LiveActivityController,
        settings: AppSettings
    ) {
        self.calendar = calendar
        self.liveActivity = liveActivity
        self.settings = settings
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: NotchTheme.Padding.sectionGap) {
            if settings.enableLiveActivity, let activity = liveActivity.currentActivity {
                liveActivityStrip(activity)
            }

            calendarCard

            if !settings.pinnedShortcuts.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(settings.pinnedShortcuts.prefix(4), id: \.self) { name in
                            NotchPillButton(name, systemImage: "bolt.fill", tone: .neutral) {
                                ShortcutsRunner.run(named: name)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .notchModulePadding()
    }

    private func liveActivityStrip(_ activity: LiveActivityItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: activity.iconName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(NotchTheme.Accent.cyan)
            Text(activity.title)
                .font(NotchTheme.Typography.body)
                .foregroundStyle(NotchTheme.Ink.primary)
                .lineLimit(1)
            if !activity.subtitle.isEmpty {
                Text(activity.subtitle)
                    .font(NotchTheme.Typography.caption)
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if let prog = activity.progress {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.16))
                        Capsule().fill(NotchTheme.Accent.cyan).frame(width: max(4, geo.size.width * prog))
                    }
                }
                .frame(width: 56, height: 4.5)

                Text("\(Int((prog * 100).rounded()))%")
                    .font(NotchTheme.Typography.caption)
                    .monospacedDigit()
                    .foregroundStyle(NotchTheme.Accent.cyan)
            }
            Button {
                liveActivity.clear()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(NotchTheme.Ink.tertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .notchCard(cornerRadius: NotchTheme.Radius.row, accent: NotchTheme.Accent.cyan, isActive: true)
    }

    @ViewBuilder
    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            NotchSectionHeader(
                icon: "calendar",
                accent: NotchTheme.Accent.crimson,
                title: L10n.t("Sıradaki Etkinlik", "Up Next")
            )

            switch calendar.accessStatus {
            case .notDetermined:
                NotchPillButton(L10n.t("Takvim İzni Ver", "Grant Calendar Access"), tone: .neutral, compact: false) {
                    calendar.requestAccess()
                }

            case .denied:
                Text(L10n.t("Takvim izni kapalı (Sistem Ayarları'ndan açabilirsin)", "Calendar access denied (enable in System Settings)"))
                    .font(NotchTheme.Typography.caption)
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .notchCard(cornerRadius: NotchTheme.Radius.card)

            case .authorized:
                if let event = calendar.nextEvent {
                    HStack(spacing: 10) {
                        Capsule()
                            .fill(NotchTheme.Accent.crimson)
                            .frame(width: 3, height: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.title)
                                .font(NotchTheme.Typography.cardTitle)
                                .foregroundStyle(NotchTheme.Ink.primary)
                                .lineLimit(2)
                            Text(event.timeBadge())
                                .font(NotchTheme.Typography.caption)
                                .monospacedDigit()
                                .foregroundStyle(NotchTheme.Ink.secondary)
                        }

                        Spacer(minLength: 6)

                        if event.meetingURL != nil {
                            NotchPillButton(
                                L10n.t("Katıl", "Join"),
                                systemImage: "video.fill",
                                tone: .solid(NotchTheme.Accent.emerald),
                                compact: false
                            ) {
                                calendar.joinMeeting(event)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .notchCard(cornerRadius: NotchTheme.Radius.card)
                } else {
                    Text(L10n.t("Bugün yaklaşan etkinlik yok", "No upcoming events today"))
                        .font(NotchTheme.Typography.body)
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .notchCard(cornerRadius: NotchTheme.Radius.card)
                }
            }
        }
    }
}
