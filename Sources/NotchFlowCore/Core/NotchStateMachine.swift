import Foundation
import Observation

public enum NotchTab: String, CaseIterable, Sendable, Identifiable {
    case home
    case shelf
    case mirror
    case focus
    case tools
    case clipboard
    case calendar

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: return L10n.s("Medya", "Media")
        case .shelf: return L10n.s("Akıllı Raf", "Smart Shelf")
        case .mirror: return L10n.s("Ayna", "Mirror")
        case .focus: return L10n.s("Odak", "Focus")
        case .tools: return L10n.s("Araçlar", "Tools")
        case .clipboard: return L10n.s("Pano", "Clipboard")
        case .calendar: return L10n.s("Takvim", "Calendar")
        }
    }

    public var systemImage: String {
        switch self {
        case .home: return "music.note"
        case .shelf: return "tray.and.arrow.down.fill"
        case .mirror: return "camera.fill"
        case .focus: return "timer"
        case .tools: return "switch.2"
        case .clipboard: return "doc.on.clipboard.fill"
        case .calendar: return "calendar"
        }
    }
}

public enum PeekPayload: Equatable, Sendable {
    case volume(level: Float, muted: Bool)
    case brightness(level: Float)
    case battery(percent: Int, isCharging: Bool)
    case bluetooth(deviceName: String, batteryPercent: Int?)
    case trackChanged(title: String, artist: String)
    case focusFinished(label: String)
    case liveActivityFinished(title: String, success: Bool)
    case statusBanner(icon: String, message: String)
}

public enum NotchPhase: Equatable, Sendable {
    case hidden
    case idle
    case ambient
    case peek(PeekPayload)
    case expanded
    case dropZone

    public var isInteractive: Bool {
        switch self {
        case .expanded, .dropZone: return true
        case .hidden, .idle, .ambient, .peek: return false
        }
    }
}

public struct NotchState: Equatable, Sendable {
    public var hasNotchedScreen: Bool
    public var phase: NotchPhase
    public var activeTab: NotchTab
    public var isMediaPlaying: Bool
    public var isFocusRunning: Bool
    public var hasLiveActivity: Bool
    public var showAmbientPill: Bool
    public var isMenuBarYielding: Bool

    public init(
        hasNotchedScreen: Bool = true,
        phase: NotchPhase = .idle,
        activeTab: NotchTab = .home,
        isMediaPlaying: Bool = false,
        isFocusRunning: Bool = false,
        hasLiveActivity: Bool = false,
        showAmbientPill: Bool = true,
        isMenuBarYielding: Bool = false
    ) {
        self.hasNotchedScreen = hasNotchedScreen
        self.phase = hasNotchedScreen ? phase : .hidden
        self.activeTab = activeTab
        self.isMediaPlaying = isMediaPlaying
        self.isFocusRunning = isFocusRunning
        self.hasLiveActivity = hasLiveActivity
        self.showAmbientPill = showAmbientPill
        self.isMenuBarYielding = isMenuBarYielding
    }

    /// Strict battery & privacy invariant: camera is ONLY active while expanded AND mirror tab is selected.
    public var isCameraMirrorActive: Bool {
        phase == .expanded && activeTab == .mirror
    }

    public var restingPhase: NotchPhase {
        guard hasNotchedScreen else { return .hidden }
        if isMenuBarYielding { return .idle }
        if hasLiveActivity || isFocusRunning {
            return .ambient
        }
        return (isMediaPlaying && showAmbientPill) ? .ambient : .idle
    }
}

public enum NotchEvent: Equatable, Sendable {
    case screenAvailabilityChanged(hasNotchedScreen: Bool)
    case hoverEntered
    case hoverExited
    case selectTab(NotchTab)
    case mediaPlaybackChanged(isPlaying: Bool)
    case focusRunningChanged(isRunning: Bool)
    case liveActivityChanged(active: Bool)
    case ambientSettingChanged(enabled: Bool)
    case menuBarHoverChanged(isHoveringMenuBar: Bool)
    case peekTriggered(PeekPayload)
    case peekExpired
    case fileDragEntered
    case fileDragExited
    case fileDropped
}

/// Pure, deterministic reducer powering NotchStore and unit tests.
public enum NotchStateReducer {
    public static func reduce(_ state: inout NotchState, event: NotchEvent) {
        switch event {
        case .screenAvailabilityChanged(let hasNotch):
            state.hasNotchedScreen = hasNotch
            if !hasNotch {
                state.phase = .hidden
                if state.activeTab == .mirror {
                    state.activeTab = .home
                }
            } else if state.phase == .hidden {
                state.phase = state.restingPhase
            }

        case .hoverEntered:
            guard state.hasNotchedScreen else { return }
            if state.phase != .dropZone {
                state.phase = .expanded
            }

        case .hoverExited:
            guard state.hasNotchedScreen else { return }
            if state.phase == .expanded || state.phase == .dropZone {
                state.phase = state.restingPhase
                // Reset mirror tab on close so reopening never unexpectedly turns on camera LED.
                if state.activeTab == .mirror {
                    state.activeTab = .home
                }
            }

        case .selectTab(let tab):
            guard state.hasNotchedScreen else { return }
            state.activeTab = tab
            if state.phase != .expanded {
                state.phase = .expanded
            }

        case .mediaPlaybackChanged(let isPlaying):
            state.isMediaPlaying = isPlaying
            guard state.hasNotchedScreen else { return }
            if state.phase == .idle || state.phase == .ambient {
                state.phase = state.restingPhase
            }

        case .focusRunningChanged(let running):
            state.isFocusRunning = running
            guard state.hasNotchedScreen else { return }
            if state.phase == .idle || state.phase == .ambient {
                state.phase = state.restingPhase
            }

        case .liveActivityChanged(let active):
            state.hasLiveActivity = active
            guard state.hasNotchedScreen else { return }
            if state.phase == .idle || state.phase == .ambient {
                state.phase = state.restingPhase
            }

        case .ambientSettingChanged(let enabled):
            state.showAmbientPill = enabled
            guard state.hasNotchedScreen else { return }
            if state.phase == .idle || state.phase == .ambient {
                state.phase = state.restingPhase
            }

        case .menuBarHoverChanged(let isHoveringMenuBar):
            state.isMenuBarYielding = isHoveringMenuBar
            guard state.hasNotchedScreen else { return }
            if state.phase == .idle || state.phase == .ambient {
                state.phase = state.restingPhase
            }

        case .peekTriggered(let payload):
            guard state.hasNotchedScreen else { return }
            // Never interrupt user while actively hovering expanded panel or dropping a file.
            if state.phase != .expanded && state.phase != .dropZone {
                state.phase = .peek(payload)
            }

        case .peekExpired:
            guard state.hasNotchedScreen else { return }
            if case .peek = state.phase {
                state.phase = state.restingPhase
            }

        case .fileDragEntered:
            guard state.hasNotchedScreen else { return }
            state.phase = .dropZone

        case .fileDragExited:
            guard state.hasNotchedScreen else { return }
            if state.phase == .dropZone {
                state.phase = state.restingPhase
            }

        case .fileDropped:
            guard state.hasNotchedScreen else { return }
            state.activeTab = .shelf
            state.phase = .expanded
        }
    }
}

@MainActor
@Observable
public final class NotchStore {
    public private(set) var state: NotchState
    public private(set) var liquidDeformation: LiquidDeformation = .zero
    public private(set) var isPointerPulling: Bool = false
    public var onCameraActiveChanged: ((Bool) -> Void)?
    public var onPhaseChanged: ((NotchPhase) -> Void)?

    private var peekTimer: DispatchWorkItem?

    public init(initialState: NotchState = NotchState()) {
        self.state = initialState
    }

    public func updateLiquidDeformation(_ deformation: LiquidDeformation, isPulling: Bool) {
        if liquidDeformation != deformation {
            liquidDeformation = deformation
        }
        if isPointerPulling != isPulling {
            isPointerPulling = isPulling
        }
    }

    public func send(_ event: NotchEvent) {
        let previousCamera = state.isCameraMirrorActive
        let previousPhase = state.phase

        NotchStateReducer.reduce(&state, event: event)

        if state.phase == .hidden || state.phase == .idle {
            if liquidDeformation != .zero {
                liquidDeformation = .zero
                isPointerPulling = false
            }
        }

        if case .peek = state.phase {
            schedulePeekExpiration()
        } else {
            peekTimer?.cancel()
            peekTimer = nil
        }

        if previousCamera != state.isCameraMirrorActive {
            onCameraActiveChanged?(state.isCameraMirrorActive)
        }
        if previousPhase != state.phase {
            onPhaseChanged?(state.phase)
        }
    }

    private func schedulePeekExpiration() {
        peekTimer?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.send(.peekExpired)
        }
        peekTimer = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: item)
    }
}
