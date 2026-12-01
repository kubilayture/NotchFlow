import AppKit
import Darwin
import Foundation
import Observation
import SwiftUI

/// Hybrid Universal Media Controller:
/// 1. Event-driven Distributed Notifications for Spotify & Apple Music (0% idle CPU, instant updates).
/// 2. MediaRemote dynamic bridge (for commands + universal Now Playing such as YouTube/VLC/browsers on macOS).
@MainActor
@Observable
public final class MediaController: NotchModule {
    public let moduleID = "media"
    public private(set) var isRunning = false

    public private(set) var currentTrack: MediaTrack?
    public private(set) var accentColor: Color = Color(red: 0.35, green: 0.55, blue: 0.95)

    public var onPlaybackStateChanged: ((Bool) -> Void)?
    public var onTrackChanged: ((MediaTrack) -> Void)?

    private var observers: [NSObjectProtocol] = []
    private var artworkCache: [String: Data] = [:]
    private var lastSignature: String?

    private typealias MRMediaRemoteSendCommandFn = @convention(c) (UInt32, AnyObject?) -> Bool
    private var sendCommandFn: MRMediaRemoteSendCommandFn?

    public init() {
        loadMediaRemoteCommandSymbol()
    }

    public func start() {
        guard !isRunning else { return }
        isRunning = true

        let center = DistributedNotificationCenter.default()

        let spotifyObs = center.addObserver(
            forName: NSNotification.Name("com.spotify.client.PlaybackStateChanged"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let info = notification.userInfo
            let stateStr = (info?["Player State"] as? String) ?? ""
            let title = (info?["Name"] as? String) ?? ""
            let artist = (info?["Artist"] as? String) ?? ""
            let album = (info?["Album"] as? String) ?? ""
            let durationMs = (info?["Duration"] as? Double) ?? 0
            let elapsed = (info?["Playback Position"] as? Double) ?? 0
            Task { @MainActor [weak self] in
                self?.handleSpotifyEvent(
                    stateStr: stateStr,
                    title: title,
                    artist: artist,
                    album: album,
                    durationMs: durationMs,
                    elapsed: elapsed
                )
            }
        }

        let musicObs = center.addObserver(
            forName: NSNotification.Name("com.apple.Music.playerInfo"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let info = notification.userInfo
            let stateStr = (info?["Player State"] as? String) ?? ""
            let title = (info?["Name"] as? String) ?? ""
            let artist = (info?["Artist"] as? String) ?? ""
            let album = (info?["Album"] as? String) ?? ""
            let totalTimeMs = (info?["Total Time"] as? Double) ?? 0
            Task { @MainActor [weak self] in
                self?.handleAppleMusicEvent(
                    stateStr: stateStr,
                    title: title,
                    artist: artist,
                    album: album,
                    totalTimeMs: totalTimeMs
                )
            }
        }

        observers = [spotifyObs, musicObs]

        // One-shot initial state query (no polling loop)
        Task {
            await queryRunningPlayersOnce()
        }
    }

    public func stop() {
        guard isRunning else { return }
        isRunning = false
        let center = DistributedNotificationCenter.default()
        for obs in observers {
            center.removeObserver(obs)
        }
        observers.removeAll()
    }

    public func onNotchExpanded() {
        guard isRunning else { return }
        Task {
            await queryRunningPlayersOnce()
        }
    }

    /// Injects deterministic state for UI preview & acceptance testing.
    public func injectPreviewTrack(_ track: MediaTrack?) {
        applyTrack(track, notifyPeek: false)
    }

    // MARK: - Playback Controls

    public func togglePlayPause() {
        guard let track = currentTrack else {
            _ = sendMediaRemoteCommand(2) // TogglePlayPause
            return
        }
        switch track.source {
        case .spotify:
            runAppleScriptAsync("tell application \"Spotify\" to playpause")
        case .appleMusic:
            runAppleScriptAsync("tell application \"Music\" to playpause")
        case .universal:
            _ = sendMediaRemoteCommand(2)
        }

        // Optimistic immediate UI update
        var updated = track
        updated.elapsedTime = track.currentElapsedTime()
        updated.elapsedTimestamp = .now
        updated.isPlaying.toggle()
        applyTrack(updated, notifyPeek: false)
    }

    public func nextTrack() {
        guard let track = currentTrack else {
            _ = sendMediaRemoteCommand(4) // NextTrack
            return
        }
        switch track.source {
        case .spotify:
            runAppleScriptAsync("tell application \"Spotify\" to next track")
        case .appleMusic:
            runAppleScriptAsync("tell application \"Music\" to next track")
        case .universal:
            _ = sendMediaRemoteCommand(4)
        }
    }

    public func previousTrack() {
        guard let track = currentTrack else {
            _ = sendMediaRemoteCommand(5) // PreviousTrack
            return
        }
        switch track.source {
        case .spotify:
            runAppleScriptAsync("tell application \"Spotify\" to previous track")
        case .appleMusic:
            runAppleScriptAsync("tell application \"Music\" to previous track")
        case .universal:
            _ = sendMediaRemoteCommand(5)
        }
    }

    public func seek(to seconds: TimeInterval) {
        guard var track = currentTrack else { return }
        let clamped = max(0, min(seconds, track.duration > 0 ? track.duration : seconds))
        switch track.source {
        case .spotify:
            runAppleScriptAsync("tell application \"Spotify\" to set player position to \(clamped)")
        case .appleMusic:
            runAppleScriptAsync("tell application \"Music\" to set player position to \(clamped)")
        case .universal:
            break
        }
        track.elapsedTime = clamped
        track.elapsedTimestamp = .now
        applyTrack(track, notifyPeek: false)
    }

    // MARK: - Notification Handlers

    private func handleSpotifyEvent(
        stateStr: String,
        title: String,
        artist: String,
        album: String,
        durationMs: Double,
        elapsed: Double
    ) {
        if stateStr == "Stopped" {
            if currentTrack?.source == .spotify {
                applyTrack(nil, notifyPeek: false)
            }
            return
        }

        guard !title.isEmpty else { return }
        let duration = durationMs > 1000 ? durationMs / 1000.0 : durationMs
        let isPlaying = (stateStr == "Playing")

        let sig = "Spotify|\(title)|\(artist)|\(album)"
        let track = MediaTrack(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            elapsedTime: elapsed,
            elapsedTimestamp: .now,
            isPlaying: isPlaying,
            source: .spotify,
            appName: "Spotify",
            artworkData: artworkCache[sig]
        )
        applyTrack(track, notifyPeek: true)

        if artworkCache[sig] == nil {
            Task { await fetchSpotifyArtwork(signature: sig) }
        }
    }

    private func handleAppleMusicEvent(
        stateStr: String,
        title: String,
        artist: String,
        album: String,
        totalTimeMs: Double
    ) {
        if stateStr == "Stopped" {
            if currentTrack?.source == .appleMusic {
                applyTrack(nil, notifyPeek: false)
            }
            return
        }

        guard !title.isEmpty else { return }
        let duration = totalTimeMs > 1000 ? totalTimeMs / 1000.0 : totalTimeMs
        let isPlaying = (stateStr == "Playing")

        let sig = "Apple Music|\(title)|\(artist)|\(album)"
        let track = MediaTrack(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            elapsedTime: 0,
            elapsedTimestamp: .now,
            isPlaying: isPlaying,
            source: .appleMusic,
            appName: "Apple Music",
            artworkData: artworkCache[sig]
        )
        applyTrack(track, notifyPeek: true)
    }

    private func applyTrack(_ track: MediaTrack?, notifyPeek: Bool) {
        let prevPlaying = currentTrack?.isPlaying ?? false
        let newSig = track?.trackSignature
        let trackChanged = (newSig != nil && newSig != lastSignature)

        currentTrack = track
        if let track {
            lastSignature = track.trackSignature
            if let data = track.artworkData {
                accentColor = ArtworkColorExtractor.accentColor(from: data)
            }
            if prevPlaying != track.isPlaying {
                onPlaybackStateChanged?(track.isPlaying)
            }
            if notifyPeek && trackChanged && track.isPlaying {
                onTrackChanged?(track)
            }
        } else {
            lastSignature = nil
            if prevPlaying {
                onPlaybackStateChanged?(false)
            }
        }
    }

    // MARK: - On-Demand Querying (Zero Polling)

    private func queryRunningPlayersOnce() async {
        let runningBundleIDs = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))

        if runningBundleIDs.contains("com.spotify.client"),
           let spotifyTrack = await querySpotifyOnce() {
            applyTrack(spotifyTrack, notifyPeek: false)
            if spotifyTrack.artworkData == nil {
                await fetchSpotifyArtwork(signature: spotifyTrack.trackSignature)
            }
            return
        }

        if runningBundleIDs.contains("com.apple.Music"),
           let musicTrack = await queryAppleMusicOnce() {
            applyTrack(musicTrack, notifyPeek: false)
            return
        }

        // Universal fallback (Safari/Chrome YouTube, VLC, Podcasts via JXA MediaRemote bridge)
        if let universalTrack = await queryUniversalMediaRemoteViaJXA() {
            applyTrack(universalTrack, notifyPeek: false)
        }
    }

    private func querySpotifyOnce() async -> MediaTrack? {
        let script = """
        tell application "Spotify"
            if player state is stopped then return ""
            set s to (player state as string)
            set t to name of current track
            set a to artist of current track
            set al to album of current track
            set d to (duration of current track) / 1000
            set p to player position
            return s & "||" & t & "||" & a & "||" & al & "||" & d & "||" & p
        end tell
        """
        guard let output = await runProcess("/usr/bin/osascript", arguments: ["-e", script]),
              !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "||")
        guard parts.count >= 6, !parts[1].isEmpty else { return nil }
        let sig = "Spotify|\(parts[1])|\(parts[2])|\(parts[3])"
        return MediaTrack(
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            duration: Double(parts[4]) ?? 0,
            elapsedTime: Double(parts[5]) ?? 0,
            elapsedTimestamp: .now,
            isPlaying: parts[0].lowercased() == "playing",
            source: .spotify,
            appName: "Spotify",
            artworkData: artworkCache[sig]
        )
    }

    private func queryAppleMusicOnce() async -> MediaTrack? {
        let script = """
        tell application "Music"
            if player state is stopped then return ""
            set s to (player state as string)
            set t to name of current track
            set a to artist of current track
            set al to album of current track
            set d to duration of current track
            set p to player position
            return s & "||" & t & "||" & a & "||" & al & "||" & d & "||" & p
        end tell
        """
        guard let output = await runProcess("/usr/bin/osascript", arguments: ["-e", script]),
              !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "||")
        guard parts.count >= 6, !parts[1].isEmpty else { return nil }
        let sig = "Apple Music|\(parts[1])|\(parts[2])|\(parts[3])"
        return MediaTrack(
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            duration: Double(parts[4]) ?? 0,
            elapsedTime: Double(parts[5]) ?? 0,
            elapsedTimestamp: .now,
            isPlaying: parts[0].lowercased() == "playing",
            source: .appleMusic,
            appName: "Apple Music",
            artworkData: artworkCache[sig]
        )
    }

    private func fetchSpotifyArtwork(signature: String) async {
        let script = "tell application \"Spotify\" to return artwork url of current track"
        guard let urlStr = await runProcess("/usr/bin/osascript", arguments: ["-e", script]),
              let url = URL(string: urlStr) else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if artworkCache.count > 24 { artworkCache.removeAll() }
            artworkCache[signature] = data
            if var current = currentTrack, current.trackSignature == signature {
                current.artworkData = data
                currentTrack = current
                accentColor = ArtworkColorExtractor.accentColor(from: data)
            }
        } catch {
            // Silently ignore network artwork failures
        }
    }

    /// Queries universal Now Playing metadata through system-entitled osascript/JXA bridge (safe on macOS 15.4+).
    private func queryUniversalMediaRemoteViaJXA() async -> MediaTrack? {
        let jxa = """
        ObjC.import('Foundation');
        try {
            const b = $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework');
            b.load;
            const cls = $.NSClassFromString('MRNowPlayingController');
            if (!cls) { '' } else {
                const c = cls.localRouteController;
                const resp = c.response;
                if (!resp || !resp.playbackQueue) { '' } else {
                    const item = resp.playbackQueue.contentItemForOffset(0);
                    const meta = item ? item.metadata : null;
                    if (!meta || !meta.title) { '' } else {
                        const title = ObjC.unwrap(meta.title) || '';
                        const artist = ObjC.unwrap(meta.trackArtistName) || ObjC.unwrap(meta.albumArtistName) || '';
                        const album = ObjC.unwrap(meta.albumName) || '';
                        const dur = meta.duration || 0;
                        const elapsed = meta.elapsedTime || 0;
                        const playing = (resp.playbackState == 1) ? '1' : '0';
                        const app = resp.playerPath && resp.playerPath.client && resp.playerPath.client.displayName ? ObjC.unwrap(resp.playerPath.client.displayName) : 'Medya';
                        [playing, title, artist, album, dur, elapsed, app].join('||');
                    }
                }
            }
        } catch (e) { '' }
        """
        guard let output = await runProcess("/usr/bin/osascript", arguments: ["-l", "JavaScript", "-e", jxa]),
              !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "||")
        guard parts.count >= 7, !parts[1].isEmpty else { return nil }
        return MediaTrack(
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            duration: Double(parts[4]) ?? 0,
            elapsedTime: Double(parts[5]) ?? 0,
            elapsedTimestamp: .now,
            isPlaying: parts[0] == "1",
            source: .universal,
            appName: parts[6]
        )
    }

    // MARK: - MediaRemote Command Loader

    private func loadMediaRemoteCommandSymbol() {
        let path = "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote"
        guard let handle = dlopen(path, RTLD_NOW) else { return }
        guard let sym = dlsym(handle, "MRMediaRemoteSendCommand") else { return }
        sendCommandFn = unsafeBitCast(sym, to: MRMediaRemoteSendCommandFn.self)
    }

    @discardableResult
    private func sendMediaRemoteCommand(_ command: UInt32) -> Bool {
        sendCommandFn?(command, nil) ?? false
    }

    private func runAppleScriptAsync(_ source: String) {
        Task.detached(priority: .userInitiated) {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", source]
            p.standardOutput = Pipe()
            p.standardError = Pipe()
            try? p.run()
        }
    }

    private func runProcess(_ executable: String, arguments: [String]) async -> String? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = arguments
                let outPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = Pipe()
                do {
                    try process.run()
                    process.waitUntilExit()
                    let data = outPipe.fileHandleForReading.readDataToEndOfFile()
                    let str = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(returning: str)
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
