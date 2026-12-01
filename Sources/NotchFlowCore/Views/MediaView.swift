import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
private final class MediaInteractionState {
    var scrubOverrideSeconds: TimeInterval?
    var isScrubbing: Bool = false
}

/// Studio-grade horizontal Dynamic Island Media Player:
/// Large 118x118 squircle album artwork with source badge on the left,
/// paired seamlessly with metadata, living waveform, scrubber, and hover-halo transport on the right.
public struct MediaView: View {
    public let media: MediaController
    public let isExpanded: Bool
    private let interaction = MediaInteractionState()

    public init(media: MediaController, isExpanded: Bool) {
        self.media = media
        self.isExpanded = isExpanded
    }

    private var isPlaying: Bool {
        media.currentTrack?.isPlaying ?? false
    }

    private var sourceBadgeColor: Color {
        switch media.currentTrack?.source {
        case .spotify: return NotchTheme.Accent.spotify
        case .appleMusic: return NotchTheme.Accent.rose
        case .universal, .none: return NotchTheme.Accent.cyan
        }
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 16) {
            artworkHero

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        if let track = media.currentTrack {
                            Text(track.title)
                                .font(.system(size: 14.5, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(NotchTheme.Ink.primary)
                                .lineLimit(1)

                            Text(track.artist.isEmpty ? track.appName : track.artist)
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(NotchTheme.Ink.secondary)
                                .lineLimit(1)
                        } else {
                            Text(L10n.t("Medya Çalmıyor", "Nothing Playing"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(NotchTheme.Ink.primary.opacity(0.90))
                            Text(L10n.t("Spotify veya Apple Music başlat", "Start Spotify or Apple Music"))
                                .font(NotchTheme.Typography.caption)
                                .foregroundStyle(NotchTheme.Ink.tertiary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    LivingWaveformBars(
                        color: media.accentColor,
                        isAnimating: isExpanded && isPlaying
                    )
                    .padding(.top, 3)
                }

                Spacer(minLength: 8)

                if let track = media.currentTrack {
                    if isExpanded && track.isPlaying && !interaction.isScrubbing {
                        TimelineView(.periodic(from: .now, by: 1.0)) { context in
                            progressScrubber(track: track, now: context.date)
                        }
                    } else {
                        progressScrubber(track: track, now: .now)
                    }
                } else {
                    VStack(spacing: 4) {
                        Capsule()
                            .fill(NotchTheme.Surface.elevatedFill)
                            .frame(height: 4.5)
                        HStack {
                            Text("0:00")
                            Spacer()
                            Text("--:--")
                        }
                        .font(.system(size: 9.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(NotchTheme.Ink.muted)
                    }
                }

                Spacer(minLength: 8)

                HStack(spacing: 18) {
                    Spacer(minLength: 0)
                    NotchCircleControlButton(
                        systemName: "backward.fill",
                        iconSize: 15,
                        diameter: 32
                    ) {
                        media.previousTrack()
                    }
                    NotchCircleControlButton(
                        systemName: isPlaying ? "pause.fill" : "play.fill",
                        iconSize: 18,
                        diameter: 38,
                        prominent: true
                    ) {
                        media.togglePlayPause()
                    }
                    NotchCircleControlButton(
                        systemName: "forward.fill",
                        iconSize: 15,
                        diameter: 32
                    ) {
                        media.nextTrack()
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 118)
        }
        .notchModulePadding()
    }

    private var artworkHero: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                if let data = media.currentTrack?.artworkData, let img = NSImage(data: data) {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    LinearGradient(
                        colors: [media.accentColor.opacity(0.90), Color(white: 0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: media.currentTrack?.source.symbolName ?? "music.note")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(NotchTheme.Ink.primary.opacity(0.88))
                }
            }
            .id(media.currentTrack?.trackSignature ?? "empty-art")
            .transition(.opacity.combined(with: .scale(scale: 0.94)))
            .frame(width: 118, height: 118)
            .clipShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.artwork, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: NotchTheme.Radius.artwork, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.28), Color.white.opacity(0.06)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(
                color: media.accentColor.opacity(isPlaying ? 0.36 : 0.12),
                radius: isPlaying ? 14 : 5,
                y: 4
            )

            if let track = media.currentTrack {
                ZStack {
                    Circle()
                        .fill(Color.black)
                        .frame(width: 24, height: 24)
                    Circle()
                        .fill(sourceBadgeColor)
                        .frame(width: 20, height: 20)
                    Image(systemName: track.source.symbolName)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(track.source == .spotify ? .black : .white)
                }
                .offset(x: -5, y: -5)
            }
        }
        .scaleEffect(isPlaying ? 1.0 : 0.94)
        .animation(AnimationTokens.contentReveal, value: isPlaying)
        .animation(AnimationTokens.tabSwitch, value: media.currentTrack?.trackSignature)
    }

    private func progressScrubber(track: MediaTrack, now: Date) -> some View {
        let elapsed = interaction.scrubOverrideSeconds ?? track.currentElapsedTime(at: now)
        let progress = track.duration > 0 ? min(1, max(0, elapsed / track.duration)) : 0
        let barHeight: CGFloat = interaction.isScrubbing ? 6.5 : 4.5

        return VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.16))
                        .frame(height: barHeight)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.white, Color.white.opacity(0.88)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(barHeight, geo.size.width * progress), height: barHeight)
                        .shadow(color: media.accentColor.opacity(interaction.isScrubbing ? 0.65 : 0.30), radius: interaction.isScrubbing ? 5 : 2)
                }
                .frame(maxHeight: .infinity)
                .animation(AnimationTokens.hoverMicro, value: interaction.isScrubbing)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard track.duration > 0, geo.size.width > 0 else { return }
                            interaction.isScrubbing = true
                            let ratio = min(1, max(0, value.location.x / geo.size.width))
                            interaction.scrubOverrideSeconds = track.duration * ratio
                        }
                        .onEnded { value in
                            defer {
                                interaction.isScrubbing = false
                                interaction.scrubOverrideSeconds = nil
                            }
                            guard track.duration > 0, geo.size.width > 0 else { return }
                            let ratio = min(1, max(0, value.location.x / geo.size.width))
                            media.seek(to: track.duration * ratio)
                        }
                )
            }
            .frame(height: 12)

            HStack {
                Text(formatTime(elapsed))
                    .contentTransition(.numericText())
                Spacer()
                Text(track.duration > 0 ? "-\(formatTime(max(0, track.duration - elapsed)))" : "--:--")
                    .contentTransition(.numericText())
            }
            .font(.system(size: 9.5, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(NotchTheme.Ink.tertiary)
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

/// Smooth 5-bar audio waveform running strictly while expanded & playing (0% CPU when paused or collapsed).
private struct LivingWaveformBars: View {
    let color: Color
    let isAnimating: Bool

    private let phases: [Double] = [0.0, 1.4, 2.7, 0.8, 2.1]
    private let speeds: [Double] = [3.2, 4.4, 3.8, 5.0, 2.9]
    private let restHeights: [CGFloat] = [5, 9, 13, 8, 4]

    var body: some View {
        if isAnimating {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
                barsRow(time: context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            barsRow(time: nil)
        }
    }

    private func barsRow(time: Double?) -> some View {
        HStack(alignment: .center, spacing: 2.5) {
            ForEach(0..<5, id: \.self) { i in
                let height: CGFloat = {
                    guard let t = time else { return restHeights[i] }
                    let wave = (sin(t * speeds[i] + phases[i]) + 1.0) * 0.5
                    let harmonic = (cos(t * (speeds[i] * 0.6) + phases[i]) + 1.0) * 0.5
                    return 4.0 + CGFloat(wave * 0.72 + harmonic * 0.28) * 15.0
                }()
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [color, color.opacity(0.62)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 2.6, height: height)
            }
        }
        .frame(height: 20)
    }
}
