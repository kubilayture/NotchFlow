import AppKit
import Foundation
import SwiftUI

public enum MediaSource: String, Sendable, Equatable {
    case spotify = "Spotify"
    case appleMusic = "Apple Music"
    case universal = "Media"

    public var symbolName: String {
        switch self {
        case .spotify: return "dot.radiowaves.left.and.right"
        case .appleMusic: return "music.note"
        case .universal: return "play.rectangle.fill"
        }
    }
}

public struct MediaTrack: Sendable, Equatable {
    public var title: String
    public var artist: String
    public var album: String
    public var duration: TimeInterval
    public var elapsedTime: TimeInterval
    public var elapsedTimestamp: Date
    public var isPlaying: Bool
    public var source: MediaSource
    public var appName: String
    public var artworkData: Data?

    public init(
        title: String,
        artist: String,
        album: String = "",
        duration: TimeInterval = 0,
        elapsedTime: TimeInterval = 0,
        elapsedTimestamp: Date = .now,
        isPlaying: Bool = false,
        source: MediaSource = .universal,
        appName: String = "Media",
        artworkData: Data? = nil
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.elapsedTime = elapsedTime
        self.elapsedTimestamp = elapsedTimestamp
        self.isPlaying = isPlaying
        self.source = source
        self.appName = appName
        self.artworkData = artworkData
    }

    public func currentElapsedTime(at now: Date = .now) -> TimeInterval {
        let raw = isPlaying ? elapsedTime + max(0, now.timeIntervalSince(elapsedTimestamp)) : elapsedTime
        if duration > 0 {
            return min(max(0, raw), duration)
        }
        return max(0, raw)
    }

    public var trackSignature: String {
        "\(source.rawValue)|\(title)|\(artist)|\(album)"
    }
}

public enum ArtworkColorExtractor {
    /// Extracts a pleasant saturated accent color from album artwork by sampling a tiny 8x8 downscaled bitmap.
    public static func accentColor(from data: Data?) -> Color {
        guard let data, let image = NSImage(data: data) else {
            return Color(red: 0.35, green: 0.55, blue: 0.95)
        }
        let size = NSSize(width: 8, height: 8)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 8,
            pixelsHigh: 8,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return Color(red: 0.35, green: 0.55, blue: 0.95)
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()

        var rSum: Double = 0
        var gSum: Double = 0
        var bSum: Double = 0
        var count: Double = 0

        for x in 0..<8 {
            for y in 0..<8 {
                if let c = rep.colorAt(x: x, y: y) {
                    let brightness = Double(c.brightnessComponent)
                    if brightness > 0.12 && brightness < 0.94 {
                        rSum += Double(c.redComponent)
                        gSum += Double(c.greenComponent)
                        bSum += Double(c.blueComponent)
                        count += 1
                    }
                }
            }
        }

        guard count > 0 else { return Color(red: 0.45, green: 0.55, blue: 0.95) }
        return Color(red: rSum / count, green: gSum / count, blue: bSum / count)
    }
}
