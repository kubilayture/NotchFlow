import AppKit

/// Non-activating borderless floating panel anchored flush to the MacBook hardware notch.
/// Never steals focus from the user's active application and passes through mouse clicks when collapsed.
@MainActor
public final class NotchPanel: NSPanel {
    public init(contentRect: CGRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        isMovableByWindowBackground = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        acceptsMouseMovedEvents = true
        ignoresMouseEvents = true

        // Render flush above menu bar and system status items so it merges seamlessly with the notch.
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 3)
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
    }

    public override var canBecomeKey: Bool { false }
    public override var canBecomeMain: Bool { false }

    public func setInteractive(_ interactive: Bool) {
        ignoresMouseEvents = !interactive
    }
}
