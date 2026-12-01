import SwiftUI

/// Dual-column Calendar, Live Activity & Shortcuts stage inspired by DynaGlance & NotchNest:
/// Left pillar showcases today's editorial date & 3-day strip; right stage surfaces Live Activities, vertical-bar events, and 1-tap Join.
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
        HStack(spacing: 14) {
            datePillar
            NotchVerticalDivider(height: 108)
            scheduleColumn
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .notchModulePadding()
    }

    private var datePillar: some View {
        let now = Date()
        let cal = Calendar.current
        let locale = Locale(identifier: L10n.current == .tr ? "tr_TR" : "en_US")
        let weekdayFmt = DateFormatter()
        weekdayFmt.locale = locale
        weekdayFmt.dateFormat = "EEE"
        let monthFmt = DateFormatter()
        monthFmt.locale = locale
        monthFmt.dateFormat = "MMM"

        let todayDay = cal.component(.day, from: now)
        let offsets = [-1, 0, 1]

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text(weekdayFmt.string(from: now).uppercased(with: locale))
                    .foregroundStyle(NotchTheme.Accent.crimson)
                Text("|")
                    .foregroundStyle(NotchTheme.Ink.muted)
                Text(monthFmt.string(from: now).uppercased(with: locale))
                    .foregroundStyle(NotchTheme.Ink.secondary)
            }
            .font(.system(size: 10, weight: .bold))
            .tracking(0.4)

            Text("\(todayDay)")
                .font(NotchTheme.Typography.dateHero)
                .monospacedDigit()
                .foregroundStyle(NotchTheme.Ink.primary)
                .padding(.top, 1)

            Spacer(minLength: 6)

            // 3-day mini calendar strip
            HStack(spacing: 4) {
                ForEach(offsets, id: \.self) { offset in
                    let date = cal.date(byAdding: .day, value: offset, to: now) ?? now
                    let dayNum = cal.component(.day, from: date)
                    let isToday = (offset == 0)
                    VStack(spacing: 1.5) {
                        Text(String(weekdayFmt.string(from: date).prefix(2)).uppercased(with: locale))
                            .font(.system(size: 7.5, weight: .semibold))
                            .foregroundStyle(isToday ? NotchTheme.Ink.primary : NotchTheme.Ink.muted)
                        Text("\(dayNum)")
                            .font(.system(size: 10, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(isToday ? NotchTheme.Ink.primary : NotchTheme.Ink.tertiary)
                    }
                    .frame(width: 28, height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isToday ? Color.white.opacity(0.14) : Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(isToday ? Color.white.opacity(0.18) : Color.clear, lineWidth: 0.5)
                            )
                    )
                }
            }
        }
        .frame(width: 96, height: 112, alignment: .topLeading)
    }

    private var scheduleColumn: some View {
        VStack(alignment: .leading, spacing: 7) {
            if settings.enableLiveActivity, let activity = liveActivity.currentActivity {
                liveActivityStrip(activity)
            }

            switch calendar.accessStatus {
            case .notDetermined:
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.t("Toplantılarını burada gör", "See your upcoming meetings"))
                        .font(NotchTheme.Typography.cardTitle)
                        .foregroundStyle(NotchTheme.Ink.primary)
                    NotchPillButton(L10n.t("Takvim İzni Ver", "Grant Calendar Access"), tone: .solid(NotchTheme.Accent.blue), compact: false) {
                        calendar.requestAccess()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            case .denied:
                Text(L10n.t("Takvim izni kapalı (Sistem Ayarları'ndan açabilirsin)", "Calendar access denied (enable in System Settings)"))
                    .font(NotchTheme.Typography.caption)
                    .foregroundStyle(NotchTheme.Ink.tertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            case .authorized:
                let maxEvents = (settings.enableLiveActivity && liveActivity.currentActivity != nil) ? 1 : 2
                let events = Array(calendar.upcomingEvents.prefix(maxEvents))
                if events.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("Bugün boş görünüyor", "All Clear Today"))
                            .font(NotchTheme.Typography.cardTitle)
                            .foregroundStyle(NotchTheme.Ink.primary.opacity(0.88))
                        Text(L10n.t("Yaklaşan toplantı veya etkinlik yok", "No upcoming meetings on your calendar"))
                            .font(NotchTheme.Typography.caption)
                            .foregroundStyle(NotchTheme.Ink.tertiary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                } else {
                    VStack(spacing: 6) {
                        ForEach(Array(events.enumerated()), id: \.element.id) { idx, event in
                            eventRow(
                                event,
                                barColor: idx == 0 ? NotchTheme.Accent.indigo : NotchTheme.Accent.emerald
                            )
                        }
                    }
                    Spacer(minLength: 0)
                }
            }

            if !settings.pinnedShortcuts.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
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
    }

    private func eventRow(_ event: CalendarEventItem, barColor: Color) -> some View {
        HStack(spacing: 9) {
            Capsule()
                .fill(barColor)
                .frame(width: 3, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .lineLimit(1)
                Text(event.timeBadge())
                    .font(NotchTheme.Typography.caption)
                    .monospacedDigit()
                    .foregroundStyle(NotchTheme.Ink.tertiary)
            }

            Spacer(minLength: 4)

            if event.meetingURL != nil {
                NotchPillButton(
                    L10n.t("Katıl", "Join"),
                    systemImage: "video.fill",
                    tone: .solid(NotchTheme.Accent.emerald)
                ) {
                    calendar.joinMeeting(event)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .notchCard(cornerRadius: NotchTheme.Radius.row)
    }

    private func liveActivityStrip(_ activity: LiveActivityItem) -> some View {
        HStack(spacing: 7) {
            Image(systemName: activity.iconName)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(NotchTheme.Accent.cyan)
            Text(activity.title)
                .font(NotchTheme.Typography.body)
                .foregroundStyle(NotchTheme.Ink.primary)
                .lineLimit(1)
            Spacer(minLength: 4)
            if let prog = activity.progress {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.16))
                        Capsule().fill(NotchTheme.Accent.cyan).frame(width: max(4, geo.size.width * prog))
                    }
                }
                .frame(width: 48, height: 4)

                Text("\(Int((prog * 100).rounded()))%")
                    .font(.system(size: 10, weight: .bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(NotchTheme.Accent.cyan)
            }
            Button {
                withAnimation(AnimationTokens.tabSwitch) {
                    liveActivity.clear()
                }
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
}
