import SwiftUI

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
            : NotchTheme.Accent.amber

        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(NotchTheme.Surface.elevatedFill, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: max(0.02, progress))
                    .stroke(accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: accent.opacity(focus.isRunning ? 0.50 : 0.14), radius: 6)

                VStack(spacing: 1) {
                    Text(focus.formattedRemaining(at: now))
                        .font(NotchTheme.Typography.timerDisplay)
                        .monospacedDigit()
                        .foregroundStyle(NotchTheme.Ink.primary)
                    Text(focus.selectedPreset.sessionTitle)
                        .font(NotchTheme.Typography.micro)
                        .foregroundStyle(NotchTheme.Ink.tertiary)
                }
            }
            .frame(width: 86, height: 86)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 5) {
                    ForEach(FocusPreset.allCases) { preset in
                        let selected = focus.selectedPreset == preset
                        Button {
                            focus.selectPreset(preset)
                        } label: {
                            Text(preset.label)
                                .font(NotchTheme.Typography.caption)
                                .monospacedDigit()
                                .foregroundStyle(selected ? NotchTheme.Ink.primary : NotchTheme.Ink.secondary)
                                .padding(.horizontal, 9)
                                .frame(height: 24)
                                .background(
                                    Capsule()
                                        .fill(selected ? accent.opacity(0.28) : NotchTheme.Surface.cardFill)
                                        .overlay(
                                            Capsule().stroke(
                                                selected ? accent.opacity(0.60) : NotchTheme.Surface.cardStroke,
                                                lineWidth: NotchTheme.Surface.strokeWidth
                                            )
                                        )
                                )
                        }
                        .buttonStyle(NotchInteractiveButtonStyle())
                    }
                }

                HStack(spacing: 7) {
                    Button {
                        focus.toggleStartPause()
                    } label: {
                        Label(
                            focus.isRunning ? L10n.t("Duraklat", "Pause") : L10n.t("Başlat", "Start"),
                            systemImage: focus.isRunning ? "pause.fill" : "play.fill"
                        )
                        .font(NotchTheme.Typography.body)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background(
                            Capsule()
                                .fill(focus.isRunning ? NotchTheme.Surface.elevatedFill : accent.opacity(0.86))
                                .overlay(Capsule().stroke(Color.white.opacity(0.20), lineWidth: NotchTheme.Surface.strokeWidth))
                        )
                    }
                    .buttonStyle(NotchInteractiveButtonStyle())

                    Button {
                        focus.addMinutes(5)
                    } label: {
                        Text(L10n.t("+5 dk", "+5m"))
                            .font(NotchTheme.Typography.caption)
                            .monospacedDigit()
                            .foregroundStyle(NotchTheme.Ink.primary.opacity(0.88))
                            .padding(.horizontal, 10)
                            .frame(height: 30)
                            .background(
                                Capsule()
                                    .fill(NotchTheme.Surface.cardFill)
                                    .overlay(Capsule().stroke(NotchTheme.Surface.cardStroke, lineWidth: NotchTheme.Surface.strokeWidth))
                            )
                    }
                    .buttonStyle(NotchInteractiveButtonStyle())

                    Button {
                        focus.reset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(NotchTheme.Ink.secondary)
                            .frame(width: 30, height: 30)
                            .background(
                                Circle()
                                    .fill(NotchTheme.Surface.cardFill)
                                    .overlay(Circle().stroke(NotchTheme.Surface.cardStroke, lineWidth: NotchTheme.Surface.strokeWidth))
                            )
                    }
                    .buttonStyle(NotchInteractiveButtonStyle())
                    .help(L10n.t("Sıfırla", "Reset"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .notchModulePadding()
    }
}
