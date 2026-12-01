import AppKit
import CoreGraphics

/// Pure hover hit-testing and timing physics (fully unit-testable).
public struct HoverPhysics: Sendable, Equatable {
    public var openDelay: TimeInterval
    public var fullScreenOpenDelay: TimeInterval
    public var closeDelay: TimeInterval
    public var expandedPadding: CGFloat
    public var fullScreenTopEdgeHeight: CGFloat

    public init(
        openDelay: TimeInterval = 0.16,
        fullScreenOpenDelay: TimeInterval = 0.25,
        closeDelay: TimeInterval = 0.22,
        expandedPadding: CGFloat = 14,
        fullScreenTopEdgeHeight: CGFloat = 3
    ) {
        self.openDelay = openDelay
        self.fullScreenOpenDelay = fullScreenOpenDelay
        self.closeDelay = closeDelay
        self.expandedPadding = expandedPadding
        self.fullScreenTopEdgeHeight = fullScreenTopEdgeHeight
    }

    /// Strict trigger zone: matches only the hardware notch width so menu bar icons never trigger accidentally.
    public func isInNotchTrigger(
        point: CGPoint,
        notchRect: CGRect,
        isFullScreenFrontmost: Bool,
        fullScreenProtection: Bool
    ) -> Bool {
        guard point.x >= notchRect.minX && point.x <= notchRect.maxX else {
            return false
        }
        if isFullScreenFrontmost && fullScreenProtection {
            // In fullscreen video/games, require deliberate push to the top 3pt bezel edge.
            let topEdgeMinY = notchRect.maxY - fullScreenTopEdgeHeight
            return point.y >= topEdgeMinY && point.y <= notchRect.maxY + 2
        }
        return point.y >= notchRect.minY && point.y <= notchRect.maxY + 2
    }

    /// Generous expanded zone with hysteresis buffer on left/right/bottom to prevent accidental collapse while clicking.
    public func isInExpandedSafeZone(point: CGPoint, expandedRect: CGRect) -> Bool {
        let padded = CGRect(
            x: expandedRect.minX - expandedPadding,
            y: expandedRect.minY - expandedPadding,
            width: expandedRect.width + expandedPadding * 2,
            height: expandedRect.height + expandedPadding + 4
        )
        return padded.contains(point)
    }

    /// Detects when the pointer is hovering over the macOS menu bar left/right of the physical notch
    /// so horizontal ambient wings can retract out of the way of Chrome/Xcode/system menu items.
    public func isInMenuBarFlank(point: CGPoint, notchRect: CGRect, screenFrame: CGRect) -> Bool {
        let inMenuBarBand = point.y >= (notchRect.minY - 4) && point.y <= (screenFrame.maxY + 2)
        guard inMenuBarBand else { return false }
        let inScreenX = point.x >= screenFrame.minX && point.x <= screenFrame.maxX
        let outsidePhysicalNotch = point.x < (notchRect.minX - 2) || point.x > (notchRect.maxX + 2)
        return inScreenX && outsidePhysicalNotch
    }

    public func effectiveOpenDelay(isFullScreenFrontmost: Bool, fullScreenProtection: Bool) -> TimeInterval {
        (isFullScreenFrontmost && fullScreenProtection) ? fullScreenOpenDelay : openDelay
    }
}

/// Event-driven hover controller with zero polling timers.
@MainActor
public final class HoverController {
    private var globalMoveMonitor: Any?
    private var localMoveMonitor: Any?
    private var globalDragMonitor: Any?
    private var activeTrackingTimer: Timer?
    private var lastTrackedPoint: CGPoint?

    private var openWorkItem: DispatchWorkItem?
    private var closeWorkItem: DispatchWorkItem?
    private var menuBarRestoreWorkItem: DispatchWorkItem?

    public var geometryProvider: () -> NotchGeometry?
    public var expandedRectProvider: () -> CGRect
    public var visibleRectProvider: () -> CGRect
    public var phaseProvider: () -> NotchPhase
    public var isExpandedProvider: () -> Bool
    public var settings: AppSettings

    public var onShouldOpen: (() -> Void)?
    public var onShouldClose: (() -> Void)?
    public var onFileDragHoveringNotch: ((Bool) -> Void)?
    public var onLiquidDeformationChanged: ((LiquidDeformation, Bool) -> Void)?
    public var onMenuBarHoverChanged: ((Bool) -> Void)?

    private var isFileDragActive = false
    private var wasDeformed = false
    private var isYieldingForMenuBar = false

    public init(
        settings: AppSettings,
        geometryProvider: @escaping () -> NotchGeometry?,
        expandedRectProvider: @escaping () -> CGRect,
        visibleRectProvider: @escaping () -> CGRect,
        phaseProvider: @escaping () -> NotchPhase,
        isExpandedProvider: @escaping () -> Bool
    ) {
        self.settings = settings
        self.geometryProvider = geometryProvider
        self.expandedRectProvider = expandedRectProvider
        self.visibleRectProvider = visibleRectProvider
        self.phaseProvider = phaseProvider
        self.isExpandedProvider = isExpandedProvider
    }

    public func start() {
        stop()

        globalMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handlePointerLocation(NSEvent.mouseLocation, isDragging: false)
            }
        }

        localMoveMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] event in
            let dragging = event.type == .leftMouseDragged
            self?.handlePointerLocation(NSEvent.mouseLocation, isDragging: dragging)
            return event
        }

        globalDragMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged, .leftMouseUp]) { [weak self] event in
            let dragging = event.type == .leftMouseDragged
            Task { @MainActor [weak self] in
                self?.handlePointerLocation(NSEvent.mouseLocation, isDragging: dragging)
            }
        }
    }

    public func stop() {
        setActivePointerTracking(false)
        if let m = globalMoveMonitor { NSEvent.removeMonitor(m) }
        if let m = localMoveMonitor { NSEvent.removeMonitor(m) }
        if let m = globalDragMonitor { NSEvent.removeMonitor(m) }
        globalMoveMonitor = nil
        localMoveMonitor = nil
        globalDragMonitor = nil
        cancelPending()
    }

    /// Runs a lightweight 60Hz mouseLocation sampler STRICTLY while the notch is expanded or in DropZone
    /// because macOS `.nonactivatingPanel` does not forward `.mouseMoved` events to local/global monitors
    /// while hovering over an inactive floating panel. Immediately stops on collapse (0.0% idle CPU).
    public func setActivePointerTracking(_ active: Bool) {
        if active {
            guard activeTrackingTimer == nil else { return }
            lastTrackedPoint = nil
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    let loc = NSEvent.mouseLocation
                    if let prev = self.lastTrackedPoint,
                       abs(prev.x - loc.x) < 1.0 && abs(prev.y - loc.y) < 1.0 {
                        return
                    }
                    self.lastTrackedPoint = loc
                    let isMouseDown = NSEvent.pressedMouseButtons != 0
                    self.handlePointerLocation(loc, isDragging: isMouseDown)
                }
            }
            RunLoop.main.add(timer, forMode: .common)
            activeTrackingTimer = timer
        } else {
            activeTrackingTimer?.invalidate()
            activeTrackingTimer = nil
            lastTrackedPoint = nil
            resetDeformationIfNeeded()
        }
    }

    public func cancelPending() {
        openWorkItem?.cancel()
        openWorkItem = nil
        closeWorkItem?.cancel()
        closeWorkItem = nil
        menuBarRestoreWorkItem?.cancel()
        menuBarRestoreWorkItem = nil
    }

    private func currentPhysics() -> HoverPhysics {
        HoverPhysics(
            openDelay: TimeInterval(settings.hoverOpenDelayMs) / 1000.0,
            fullScreenOpenDelay: max(0.25, TimeInterval(settings.hoverOpenDelayMs) / 1000.0 + 0.09),
            closeDelay: TimeInterval(settings.hoverCloseDelayMs) / 1000.0
        )
    }

    private func handlePointerLocation(_ location: CGPoint, isDragging: Bool) {
        guard let geometry = geometryProvider() else {
            cancelPending()
            resetDeformationIfNeeded()
            return
        }

        // Update liquid magnetic deformation when cursor is inside or within 48pt of the visible notch
        let phase = phaseProvider()
        let visibleRect = visibleRectProvider()
        let nextDeformation = LiquidPhysics.deformation(
            screenPointer: location,
            visibleScreenRect: visibleRect,
            phase: phase,
            intensityMultiplier: settings.elasticityPreset.multiplier
        )
        if nextDeformation != .zero {
            wasDeformed = true
            onLiquidDeformationChanged?(nextDeformation, true)
        } else {
            resetDeformationIfNeeded()
        }

        let physics = currentPhysics()
        let isFullScreen = isFrontmostWindowFullScreen(on: geometry.screenFrame)

        // Yield horizontal Side-Wings ambient pill immediately whenever the user accesses the macOS menu bar.
        if settings.ambientPillStyle == .sideWings && !isExpandedProvider() {
            let inMenuFlank = physics.isInMenuBarFlank(
                point: location,
                notchRect: geometry.notchRect,
                screenFrame: geometry.screenFrame
            )
            if inMenuFlank {
                menuBarRestoreWorkItem?.cancel()
                menuBarRestoreWorkItem = nil
                if !isYieldingForMenuBar {
                    isYieldingForMenuBar = true
                    onMenuBarHoverChanged?(true)
                }
            } else if isYieldingForMenuBar && location.y < geometry.notchRect.minY - 20 {
                if menuBarRestoreWorkItem == nil {
                    let restore = DispatchWorkItem { [weak self] in
                        guard let self else { return }
                        self.menuBarRestoreWorkItem = nil
                        self.isYieldingForMenuBar = false
                        self.onMenuBarHoverChanged?(false)
                    }
                    menuBarRestoreWorkItem = restore
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: restore)
                }
            }
        } else if isYieldingForMenuBar {
            menuBarRestoreWorkItem?.cancel()
            menuBarRestoreWorkItem = nil
            isYieldingForMenuBar = false
            onMenuBarHoverChanged?(false)
        }

        if isDragging && settings.isTabEnabled(.shelf) {
            let nearNotch = physics.isInNotchTrigger(
                point: location,
                notchRect: geometry.notchRect.insetBy(dx: -40, dy: -20),
                isFullScreenFrontmost: false,
                fullScreenProtection: false
            )
            if nearNotch != isFileDragActive {
                isFileDragActive = nearNotch
                onFileDragHoveringNotch?(nearNotch)
            }
            return
        } else if isFileDragActive {
            isFileDragActive = false
            onFileDragHoveringNotch?(false)
        }

        if isExpandedProvider() {
            openWorkItem?.cancel()
            openWorkItem = nil

            let stillInside = physics.isInExpandedSafeZone(point: location, expandedRect: expandedRectProvider())
            if stillInside {
                closeWorkItem?.cancel()
                closeWorkItem = nil
            } else if closeWorkItem == nil {
                let item = DispatchWorkItem { [weak self] in
                    self?.closeWorkItem = nil
                    self?.onShouldClose?()
                }
                closeWorkItem = item
                DispatchQueue.main.asyncAfter(deadline: .now() + physics.closeDelay, execute: item)
            }
        } else {
            closeWorkItem?.cancel()
            closeWorkItem = nil

            let triggerRect: CGRect = (phase == .ambient && settings.ambientPillStyle == .belowNotch)
                ? CGRect(
                    x: geometry.notchRect.minX,
                    y: geometry.notchRect.minY - 24,
                    width: geometry.notchRect.width,
                    height: geometry.notchRect.height + 24
                )
                : geometry.notchRect

            let inTrigger = physics.isInNotchTrigger(
                point: location,
                notchRect: triggerRect,
                isFullScreenFrontmost: isFullScreen,
                fullScreenProtection: settings.enableFullScreenProtection
            )

            if inTrigger {
                if openWorkItem == nil {
                    let delay = physics.effectiveOpenDelay(
                        isFullScreenFrontmost: isFullScreen,
                        fullScreenProtection: settings.enableFullScreenProtection
                    )
                    let item = DispatchWorkItem { [weak self] in
                        self?.openWorkItem = nil
                        self?.onShouldOpen?()
                    }
                    openWorkItem = item
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
                }
            } else {
                openWorkItem?.cancel()
                openWorkItem = nil
            }
        }
    }

    private func resetDeformationIfNeeded() {
        if wasDeformed {
            wasDeformed = false
            onLiquidDeformationChanged?(.zero, false)
        }
    }

    /// Lightweight check whether the frontmost app occupies the full built-in screen (menu bar hidden / fullscreen space).
    private func isFrontmostWindowFullScreen(on screenFrame: CGRect) -> Bool {
        // When an app enters macOS native fullscreen, menuBarHeight effectively collapses (visibleFrame == frame).
        guard let builtIn = NSScreen.screens.first(where: { $0.frame == screenFrame }) else {
            return false
        }
        let topDelta = builtIn.frame.maxY - builtIn.visibleFrame.maxY
        return topDelta < 4
    }
}
