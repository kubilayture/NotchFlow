import SwiftUI

public struct QuickToolsView: View {
    public let tools: QuickToolsController
    public let isExpanded: Bool

    public init(tools: QuickToolsController, isExpanded: Bool = true) {
        self.tools = tools
        self.isExpanded = isExpanded
    }

    public var body: some View {
        Group {
            if tools.isShowingKeepAwakePicker {
                keepAwakeDurationPicker
                    .transition(.opacity)
            } else {
                toolsGrid
                    .transition(.opacity)
            }
        }
        .notchModulePadding()
        .animation(.snappy(duration: 0.2), value: tools.isShowingKeepAwakePicker)
    }

    private var toolsGrid: some View {
        VStack(spacing: NotchTheme.Padding.itemGap) {
            HStack(spacing: NotchTheme.Padding.itemGap) {
                keepAwakeTile

                toolTile(
                    icon: tools.isDarkMode ? "moon.stars.fill" : "sun.max.fill",
                    title: tools.isDarkMode ? L10n.t("Koyu Tema", "Dark Mode") : L10n.t("Açık Tema", "Light Mode"),
                    subtitle: L10n.t("Görünümü değiştir", "Toggle appearance"),
                    isActive: tools.isDarkMode,
                    accent: NotchTheme.Accent.indigo
                ) {
                    tools.toggleDarkMode()
                }
            }

            HStack(spacing: NotchTheme.Padding.itemGap) {
                toolTile(
                    icon: "camera.viewfinder",
                    title: L10n.t("Ekran Görüntüsü", "Screenshot"),
                    subtitle: L10n.t("Alan seç & panoya kopyala", "Select area & copy"),
                    isActive: false,
                    accent: NotchTheme.Accent.blue
                ) {
                    tools.captureAreaScreenshotToClipboard()
                }

                toolTile(
                    icon: "lock.fill",
                    title: L10n.t("Ekranı Kilitle", "Lock Screen"),
                    subtitle: L10n.t("Anında kilitle", "Lock immediately"),
                    isActive: false,
                    accent: NotchTheme.Accent.crimson
                ) {
                    tools.lockScreen()
                }
            }
        }
    }

    @ViewBuilder
    private var keepAwakeTile: some View {
        if isExpanded && tools.isKeepAwakeActive && tools.keepAwakeEndDate != nil {
            TimelineView(.periodic(from: .now, by: 1.0)) { ctx in
                toolTile(
                    icon: "cup.and.saucer.fill",
                    title: L10n.t("Uyanık Tut", "Keep Awake"),
                    subtitle: tools.remainingKeepAwakeText(at: ctx.date),
                    isActive: true,
                    accent: NotchTheme.Accent.amber
                ) {
                    tools.isShowingKeepAwakePicker = true
                }
            }
        } else {
            toolTile(
                icon: tools.isKeepAwakeActive ? "cup.and.saucer.fill" : "cup.and.saucer",
                title: L10n.t("Uyanık Tut", "Keep Awake"),
                subtitle: tools.remainingKeepAwakeText(),
                isActive: tools.isKeepAwakeActive,
                accent: NotchTheme.Accent.amber
            ) {
                tools.isShowingKeepAwakePicker = true
            }
        }
    }

    private var keepAwakeDurationPicker: some View {
        let topRow: [KeepAwakeDuration] = [.min5, .min10, .min15, .min30]
        let bottomRow: [KeepAwakeDuration] = [.hour1, .hour2, .indefinite]

        return VStack(spacing: NotchTheme.Padding.sectionGap) {
            NotchSectionHeader(
                icon: "cup.and.saucer.fill",
                accent: NotchTheme.Accent.amber,
                title: L10n.t("Uyanık Tut Süresi", "Keep Awake Duration")
            ) {
                HStack(spacing: 6) {
                    if tools.isKeepAwakeActive {
                        NotchPillButton(L10n.t("Kapat", "Stop"), tone: .destructive) {
                            tools.stopKeepAwake()
                        }
                    }
                    NotchPillButton(L10n.t("Geri", "Back"), tone: .neutral) {
                        tools.isShowingKeepAwakePicker = false
                    }
                }
            }

            HStack(spacing: 7) {
                ForEach(topRow) { duration in
                    durationPill(duration)
                }
            }

            HStack(spacing: 7) {
                ForEach(bottomRow) { duration in
                    durationPill(duration)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func durationPill(_ duration: KeepAwakeDuration) -> some View {
        let isSelected = tools.isKeepAwakeActive && tools.keepAwakeDuration == duration
        return Button {
            tools.startKeepAwake(duration: duration)
        } label: {
            Text(duration.shortTitle)
                .font(NotchTheme.Typography.body)
                .foregroundStyle(isSelected ? Color.black : NotchTheme.Ink.primary.opacity(0.92))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(
                    RoundedRectangle(cornerRadius: NotchTheme.Radius.row, style: .continuous)
                        .fill(isSelected ? NotchTheme.Accent.amber : NotchTheme.Surface.cardFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: NotchTheme.Radius.row, style: .continuous)
                                .stroke(
                                    isSelected ? NotchTheme.Accent.amber : NotchTheme.Surface.cardStroke,
                                    lineWidth: NotchTheme.Surface.strokeWidth
                                )
                        )
                )
        }
        .buttonStyle(NotchInteractiveButtonStyle())
    }

    private func toolTile(
        icon: String,
        title: String,
        subtitle: String,
        isActive: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isActive ? accent.opacity(0.26) : NotchTheme.Surface.elevatedFill)
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(isActive ? accent : NotchTheme.Ink.primary.opacity(0.88))
                }

                VStack(alignment: .leading, spacing: 1.5) {
                    Text(title)
                        .font(NotchTheme.Typography.body)
                        .foregroundStyle(NotchTheme.Ink.primary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(NotchTheme.Typography.micro)
                        .monospacedDigit()
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .notchCard(cornerRadius: NotchTheme.Radius.card, accent: accent, isActive: isActive)
            .contentShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous))
        }
        .buttonStyle(NotchInteractiveButtonStyle())
    }
}
