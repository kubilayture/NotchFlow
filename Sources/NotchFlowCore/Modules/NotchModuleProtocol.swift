import Foundation

/// Modular lifecycle protocol for every NotchFlow capability.
/// Disabled or inactive modules stay asleep with 0% CPU consumption.
@MainActor
public protocol NotchModule: AnyObject {
    var moduleID: String { get }
    var isRunning: Bool { get }
    func start()
    func stop()
    func onNotchExpanded()
    func onNotchCollapsed()
}

public extension NotchModule {
    func onNotchExpanded() {}
    func onNotchCollapsed() {}
}
