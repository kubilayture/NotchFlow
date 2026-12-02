import SwiftUI

/// Studio Control Center 2x2 Quick Tools with top-lit glass tiles, hover halo blooms,
/// and inline Keep Awake duration selector.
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
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            } else {
                toolsGrid
                    .transition(.opacity)
            }
        }
        .notchModulePadding()
        .animation(AnimationTokens.tabSwitch, value: tools.isShowingKeepAwakePicker)
    }

    private var toolsGrid: some View {
        VStack(spacing: NotchTheme.Padding.itemGap) {
            HStack(spacing: NotchTheme.Padding.itemGap) {
                keepAwakeTile

                QuickToolStudioTile(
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
                QuickToolStudioTile(
                    icon: "camera.viewfinder",
                    title: L10n.t("Ekran Görüntüsü", "Screenshot"),
                    subtitle: L10n.t("Alan seç & panoya kopyala", "Select area & copy"),
                    isActive: false,
                    accent: NotchTheme.Accent.blue
                ) {
                    tools.captureAreaScreenshotToClipboard()
                }

                QuickToolStudioTile(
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
                QuickToolStudioTile(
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
            QuickToolStudioTile(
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
        let bottomRow: [KeepAwakeDuration] = [.hour1, .hour2, .hour4, .indefinite]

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
                    KeepAwakeDurationChip(
                        duration: duration,
                        isSelected: tools.isKeepAwakeActive && tools.keepAwakeDuration == duration
                    ) {
                        tools.startKeepAwake(duration: duration)
                    }
                }
            }

            HStack(spacing: 7) {
                ForEach(bottomRow) { duration in
                    KeepAwakeDurationChip(
                        duration: duration,
                        isSelected: tools.isKeepAwakeActive && tools.keepAwakeDuration == duration
                    ) {
                        tools.startKeepAwake(duration: duration)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

private struct QuickToolStudioTile: View {
    let icon: String
    let title: String
    let subtitle: String
    let isActive: Bool
    let accent: Color
    let action: () -> Void

    private let hover = HoverTrackingState()

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isActive ? accent.opacity(0.28) : Color.white.opacity(hover.isHovered ? 0.16 : 0.10))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isActive ? accent : (hover.isHovered ? .white : NotchTheme.Ink.primary.opacity(0.86)))
                        .contentTransition(.symbolEffect(.replace))
                }
                .scaleEffect(hover.isHovered ? 1.05 : 1.0)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(NotchTheme.Typography.cardTitle)
                        .foregroundStyle(NotchTheme.Ink.primary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(NotchTheme.Typography.micro)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(isActive ? accent.opacity(0.90) : NotchTheme.Ink.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .notchCard(cornerRadius: NotchTheme.Radius.card, accent: accent, isActive: isActive, isHovered: hover.isHovered)
            .contentShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous))
        }
        .buttonStyle(NotchInteractiveButtonStyle(pressedScale: 0.96))
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
    }
}

private struct KeepAwakeDurationChip: View {
    let duration: KeepAwakeDuration
    let isSelected: Bool
    let action: () -> Void

    private let hover = HoverTrackingState()

    var body: some View {
        Button(action: action) {
            Text(duration.shortTitle)
                .font(NotchTheme.Typography.body)
                .lineLimit(1)
                .minimumScaleFactor(0.88)
                .foregroundStyle(isSelected ? Color.black : NotchTheme.Ink.primary.opacity(0.92))
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(
                    RoundedRectangle(cornerRadius: NotchTheme.Radius.row, style: .continuous)
                        .fill(isSelected ? NotchTheme.Accent.amber : Color.white.opacity(hover.isHovered ? 0.14 : 0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: NotchTheme.Radius.row, style: .continuous)
                                .stroke(
                                    isSelected ? NotchTheme.Accent.amber : Color.white.opacity(hover.isHovered ? 0.22 : 0.11),
                                    lineWidth: NotchTheme.Surface.strokeWidth
                                )
                        )
                )
        }
        .buttonStyle(NotchInteractiveButtonStyle(pressedScale: 0.95))
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
    }
}
