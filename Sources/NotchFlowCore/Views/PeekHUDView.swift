import SwiftUI

public struct PeekHUDView: View {
    public let payload: PeekPayload
    public let notchWidth: CGFloat

    public init(payload: PeekPayload, notchWidth: CGFloat) {
        self.payload = payload
        self.notchWidth = notchWidth
    }

    public var body: some View {
        HStack(spacing: 10) {
            switch payload {
            case .volume(let level, let muted):
                Image(systemName: muted || level < 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(muted ? NotchTheme.Accent.crimson : NotchTheme.Ink.primary)
                Text(L10n.t("Ses", "Volume"))
                    .font(NotchTheme.Typography.body)
                    .foregroundStyle(NotchTheme.Ink.secondary)
                progressBar(value: muted ? 0 : Double(level), tint: muted ? NotchTheme.Accent.crimson : .white)
                    .frame(maxWidth: .infinity)
                Text("\(Int((muted ? 0 : level) * 100))%")
                    .font(NotchTheme.Typography.body)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .frame(width: 36, alignment: .trailing)

            case .brightness(let level):
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.amber)
                Text(L10n.t("Parlaklık", "Brightness"))
                    .font(NotchTheme.Typography.body)
                    .foregroundStyle(NotchTheme.Ink.secondary)
                progressBar(value: Double(level), tint: NotchTheme.Accent.amber)
                    .frame(maxWidth: .infinity)
                Text("\(Int(level * 100))%")
                    .font(NotchTheme.Typography.body)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .frame(width: 36, alignment: .trailing)

            case .battery(let percent, let isCharging):
                Image(systemName: isCharging ? "battery.100percent.bolt" : "battery.75percent")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isCharging ? NotchTheme.Accent.emerald : NotchTheme.Ink.primary)
                Text(isCharging ? L10n.t("Şarj Oluyor", "Charging") : L10n.t("Pil Gücünde", "On Battery"))
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.secondary)
                Spacer()
                Text(L10n.t("%\(percent)", "\(percent)%"))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(isCharging ? NotchTheme.Accent.emerald : NotchTheme.Ink.primary)

            case .bluetooth(let deviceName, let battery):
                Image(systemName: "airpodspro")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NotchTheme.Ink.primary)
                Text(deviceName)
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .lineLimit(1)
                Spacer()
                if let battery {
                    Text(L10n.t("%\(battery)", "\(battery)%"))
                        .font(NotchTheme.Typography.body)
                        .monospacedDigit()
                        .foregroundStyle(NotchTheme.Accent.emerald)
                } else {
                    Text(L10n.t("Bağlandı", "Connected"))
                        .font(NotchTheme.Typography.caption)
                        .foregroundStyle(NotchTheme.Accent.emerald)
                }

            case .trackChanged(let title, let artist):
                Image(systemName: "music.note")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(NotchTheme.Ink.primary)
                Text(title)
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .lineLimit(1)
                if !artist.isEmpty {
                    Text("• \(artist)")
                        .font(NotchTheme.Typography.caption)
                        .foregroundStyle(NotchTheme.Ink.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)

            case .focusFinished(let label):
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.emerald)
                Text(L10n.t("\(label) Tamamlandı", "\(label) Complete"))
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                Spacer(minLength: 0)

            case .liveActivityFinished(let title, let success):
                Image(systemName: success ? "checkmark.circle.fill" : "xmark.octagon.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(success ? NotchTheme.Accent.emerald : NotchTheme.Accent.crimson)
                Text("\(title) \(success ? L10n.t("Tamamlandı", "Completed") : L10n.t("Hata Verdi", "Failed"))")
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                    .lineLimit(1)
                Spacer(minLength: 0)

            case .statusBanner(let icon, let message):
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.cyan)
                Text(message)
                    .font(NotchTheme.Typography.body)
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.92))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, NotchTheme.Padding.horizontal)
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    private func progressBar(value: Double, tint: Color) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.16))
                Capsule()
                    .fill(tint)
                    .frame(width: max(5.5, geo.size.width * min(1, max(0, value))))
                    .shadow(color: tint.opacity(0.35), radius: 4)
            }
        }
        .frame(height: 5.5)
    }
}
