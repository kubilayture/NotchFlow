import SwiftUI

/// Studio Pomodoro & Deep Focus stage inspired by crisp hardware timers:
/// Bold tabular countdown + mode badge + glowing progress bar on the left,
/// separated by a vertical hairline from a compact 4-preset selector rail on the right.
public struct FocusView: View {
    public let focus: FocusTimerController
    public let isExpanded: Bool

    public init(focus: FocusTimerController, isExpanded: Bool) {
        self.focus = focus
        self.isExpanded = isExpanded
    }

    public var body: some View {
        if isExpanded && focus.isRunning {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                content(now: context.date)
            }
        } else {
            content(now: .now)
        }
    }

    private func content(now: Date) -> some View {
        let progress = focus.progress(at: now)
        let accent: Color = focus.selectedPreset == .break5
            ? NotchTheme.Accent.emerald
            : NotchTheme.Accent.blue

        return HStack(spacing: 14) {
            VStack(spacing: 0) {
                // Status mode pill
                HStack(spacing: 5) {
                    Circle()
                        .fill(accent)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: accent.opacity(focus.isRunning ? 0.85 : 0.2), radius: 3)
                    Text(focus.selectedPreset.sessionTitle)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(accent)
                }
                .padding(.horizontal, 10)
                .frame(height: 22)
                .background(
                    Capsule()
                        .fill(accent.opacity(0.14))
                        .overlay(Capsule().stroke(accent.opacity(0.32), lineWidth: NotchTheme.Surface.strokeWidth))
                )

                Spacer(minLength: 6)

                // Hero tabular countdown + razor-clean progress underline
                VStack(spacing: 5) {
                    Text(focus.formattedRemaining(at: now))
                        .font(NotchTheme.Typography.timerHero)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(focus.isRunning ? accent : NotchTheme.Ink.primary)
                        .shadow(color: focus.isRunning ? accent.opacity(0.28) : .clear, radius: 10)
                        .animation(AnimationTokens.tabSwitch, value: focus.isRunning)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.13))
                            Capsule()
                                .fill(accent)
                                .frame(width: max(4, geo.size.width * progress))
                                .shadow(color: accent.opacity(0.55), radius: 4)
                        }
                    }
                    .frame(width: 146, height: 3)
                }

                Spacer(minLength: 8)

                // Centered studio transport controls
                HStack(spacing: 14) {
                    NotchCircleControlButton(
                        systemName: "arrow.counterclockwise",
                        iconSize: 12,
                        diameter: 30
                    ) {
                        focus.reset()
                    }
                    .help(L10n.t("Sıfırla", "Reset"))

                    NotchCircleControlButton(
                        systemName: focus.isRunning ? "pause.fill" : "play.fill",
                        iconSize: 15,
                        diameter: 36,
                        prominent: true,
                        tint: accent
                    ) {
                        focus.toggleStartPause()
                    }

                    NotchPillButton(L10n.t("+5 dk", "+5m"), tone: .neutral) {
                        focus.addMinutes(5)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            NotchVerticalDivider(height: 108)

            // Right compact preset rail
            VStack(spacing: 5) {
                ForEach(FocusPreset.allCases) { preset in
                    FocusPresetRow(
                        preset: preset,
                        isSelected: focus.selectedPreset == preset,
                        accent: preset == .break5 ? NotchTheme.Accent.emerald : NotchTheme.Accent.blue
                    ) {
                        withAnimation(AnimationTokens.tabSwitch) {
                            focus.selectPreset(preset)
                        }
                    }
                }
            }
            .frame(width: 148)
        }
        .notchModulePadding()
    }
}

private struct FocusPresetRow: View {
    let preset: FocusPreset
    let isSelected: Bool
    let accent: Color
    let action: () -> Void

    private let hover = HoverTrackingState()

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(isSelected ? accent : Color.white.opacity(0.24))
                    .frame(width: 5, height: 5)
                Text(preset.sessionTitle)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? NotchTheme.Ink.primary : NotchTheme.Ink.secondary)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text(preset.label)
                    .font(.system(size: 9.5, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? accent : NotchTheme.Ink.tertiary)
            }
            .padding(.horizontal, 8)
            .frame(height: 25)
            .notchCard(
                cornerRadius: NotchTheme.Radius.compact,
                accent: accent,
                isActive: isSelected,
                isHovered: hover.isHovered
            )
            .contentShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.compact, style: .continuous))
        }
        .buttonStyle(NotchInteractiveButtonStyle(pressedScale: 0.96))
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
    }
}
