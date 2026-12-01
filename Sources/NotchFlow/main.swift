import AppKit
import NotchFlowCore

@MainActor
private func launchNotchFlow() {
    let app = NSApplication.shared
    let delegate = NotchFlowCoordinator()
    app.delegate = delegate
    app.run()
}

launchNotchFlow()
