import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
private final class MediaInteractionState {
    var scrubOverrideSeconds: TimeInterval?
    var isScrubbing: Bool = false
}

/// Pure, ultra-clean iPhone Dynamic Island Music Player aligned with NotchTheme tokens.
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

    public var body: some View {
        VStack(spacing: 11) {
            HStack(spacing: 12) {
                artworkView

                VStack(alignment: .leading, spacing: 3) {
                    if let track = media.currentTrack {
                        Text(track.title)
                            .font(NotchTheme.Typography.heroTitle)
                            .foregroundStyle(NotchTheme.Ink.primary)
                            .lineLimit(1)

                        HStack(spacing: 5) {
                            Text(track.artist.isEmpty ? track.album : track.artist)
                                .font(NotchTheme.Typography.body)
                                .foregroundStyle(NotchTheme.Ink.secondary)
                                .lineLimit(1)

                            Text("• \(track.appName)")
                                .font(NotchTheme.Typography.caption)
                                .foregroundStyle(NotchTheme.Ink.tertiary)
                                .lineLimit(1)
                        }
                    } else {
                        Text(L10n.t("Medya Çalmıyor", "Nothing Playing"))
                            .font(NotchTheme.Typography.heroTitle)
                            .foregroundStyle(NotchTheme.Ink.primary.opacity(0.90))
                        Text(L10n.t("Spotify, Apple Music veya tarayıcıdan başlat", "Start playback in Spotify, Apple Music, or browser"))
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
            }

            if let track = media.currentTrack {
                if isExpanded && track.isPlaying && !interaction.isScrubbing {
                    TimelineView(.periodic(from: .now, by: 1.0)) { context in
                        progressScrubber(track: track, now: context.date)
                    }
                } else {
                    progressScrubber(track: track, now: .now)
                }
            } else {
                Capsule()
                    .fill(NotchTheme.Surface.elevatedFill)
                    .frame(height: 4.5)
                    .padding(.vertical, 5)
            }

            HStack(spacing: 34) {
                Spacer(minLength: 0)
                controlButton("backward.fill", size: 16.5) {
                    media.previousTrack()
                }
                controlButton(
                    isPlaying ? "pause.fill" : "play.fill",
                    size: 21,
                    prominent: true
                ) {
                    media.togglePlayPause()
                }
                controlButton("forward.fill", size: 16.5) {
                    media.nextTrack()
                }
                Spacer(minLength: 0)
            }
        }
        .notchModulePadding()
    }

    @ViewBuilder
    private var artworkView: some View {
        ZStack {
            if let data = media.currentTrack?.artworkData, let img = NSImage(data: data) {
                Image(nsImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                LinearGradient(
                    colors: [media.accentColor.opacity(0.92), Color(white: 0.14)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: media.currentTrack?.source.symbolName ?? "music.note")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.9))
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.media, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: NotchTheme.Radius.media, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.24), Color.white.opacity(0.06)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: NotchTheme.Surface.strokeWidth
                )
        )
        .scaleEffect(isPlaying ? 1.0 : 0.92)
        .shadow(color: media.accentColor.opacity(isPlaying ? 0.36 : 0.10), radius: isPlaying ? 10 : 4, y: 3)
        .animation(.spring(response: 0.36, dampingFraction: 0.72), value: isPlaying)
    }

    private func progressScrubber(track: MediaTrack, now: Date) -> some View {
        let elapsed = interaction.scrubOverrideSeconds ?? track.currentElapsedTime(at: now)
        let progress = track.duration > 0 ? min(1, max(0, elapsed / track.duration)) : 0
        let barHeight: CGFloat = interaction.isScrubbing ? 6.5 : 4.5

        return HStack(spacing: 8) {
            Text(formatTime(elapsed))
                .font(NotchTheme.Typography.caption)
                .monospacedDigit()
                .foregroundStyle(NotchTheme.Ink.tertiary)
                .frame(width: 30, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.16))
                        .frame(height: barHeight)
                    Capsule()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: max(barHeight, geo.size.width * progress), height: barHeight)
                        .shadow(color: media.accentColor.opacity(0.35), radius: 3)
                }
                .frame(maxHeight: .infinity)
                .animation(.spring(response: 0.20, dampingFraction: 0.72), value: interaction.isScrubbing)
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
            .frame(height: 14)

            Text(track.duration > 0 ? "-\(formatTime(max(0, track.duration - elapsed)))" : "--:--")
                .font(NotchTheme.Typography.caption)
                .monospacedDigit()
                .foregroundStyle(NotchTheme.Ink.tertiary)
                .frame(width: 36, alignment: .trailing)
        }
    }

    private func controlButton(_ systemName: String, size: CGFloat, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(NotchTheme.Ink.primary)
                .frame(width: prominent ? 38 : 30, height: prominent ? 38 : 30)
                .background {
                    if prominent {
                        Circle()
                            .fill(NotchTheme.Surface.elevatedFill)
                            .overlay(Circle().stroke(NotchTheme.Surface.elevatedStroke, lineWidth: NotchTheme.Surface.strokeWidth))
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(NotchInteractiveButtonStyle(pressedScale: 0.88))
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

/// Smooth 5-bar audio waveform: animates strictly while expanded & playing (0% CPU when paused or collapsed).
private struct LivingWaveformBars: View {
    let color: Color
    let isAnimating: Bool

    private let phases: [Double] = [0.0, 1.4, 2.7, 0.8, 2.1]
    private let speeds: [Double] = [3.1, 4.3, 3.7, 4.9, 2.8]
    private let restHeights: [CGFloat] = [5, 8, 12, 7, 4]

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
                    return 4.0 + CGFloat(wave * 0.7 + harmonic * 0.3) * 16.0
                }()
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [color, color.opacity(0.65)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 2.8, height: height)
            }
        }
        .frame(height: 22)
    }
}
