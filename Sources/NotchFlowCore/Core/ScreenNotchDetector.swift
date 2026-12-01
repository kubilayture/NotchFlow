import AppKit
import CoreGraphics

/// Pure value description of a display for deterministic notch detection and unit testing.
public struct ScreenDescriptor: Sendable, Equatable {
    public let id: UInt32
    public let name: String
    public let frame: CGRect
    public let safeAreaTop: CGFloat
    public let auxLeftWidth: CGFloat
    public let auxRightWidth: CGFloat
    public let isBuiltIn: Bool

    public init(
        id: UInt32,
        name: String,
        frame: CGRect,
        safeAreaTop: CGFloat,
        auxLeftWidth: CGFloat,
        auxRightWidth: CGFloat,
        isBuiltIn: Bool
    ) {
        self.id = id
        self.name = name
        self.frame = frame
        self.safeAreaTop = safeAreaTop
        self.auxLeftWidth = auxLeftWidth
        self.auxRightWidth = auxRightWidth
        self.isBuiltIn = isBuiltIn
    }
}

/// Exact geometry of the hardware notch on the built-in MacBook display.
public struct NotchGeometry: Sendable, Equatable {
    public let screenID: UInt32
    public let screenFrame: CGRect
    public let notchRect: CGRect

    public var notchWidth: CGFloat { notchRect.width }
    public var notchHeight: CGFloat { notchRect.height }

    public init(screenID: UInt32, screenFrame: CGRect, notchRect: CGRect) {
        self.screenID = screenID
        self.screenFrame = screenFrame
        self.notchRect = notchRect
    }

    /// Computes a top-centered rectangle flush with the top edge of the MacBook display.
    public func topCenteredRect(size: CGSize) -> CGRect {
        let centerX = notchRect.midX
        let originX = (centerX - size.width / 2.0).rounded()
        let originY = screenFrame.maxY - size.height
        return CGRect(x: originX, y: originY, width: size.width, height: size.height)
    }

    /// Fixed transparent host window frame large enough to hold all animated states without calling setFrame per frame.
    public func hostWindowFrame(maxSize: CGSize) -> CGRect {
        topCenteredRect(size: maxSize)
    }
}

public enum ScreenNotchDetector {
    public static let minimumNotchWidth: CGFloat = 140
    public static let fallbackNotchWidth: CGFloat = 196

    /// Strictly detects only the built-in MacBook display with a hardware notch (`safeAreaTop > 0`).
    /// Returns `nil` when only external monitors or non-notched displays are active.
    public static func detectNotch(from screens: [ScreenDescriptor]) -> NotchGeometry? {
        // Prefer built-in screen with a physical notch; fall back only if another screen reports a real safeAreaTop > 0.
        let notchedScreens = screens.filter { $0.safeAreaTop > 0 }
        guard let target = notchedScreens.first(where: { $0.isBuiltIn }) ?? notchedScreens.first else {
            return nil
        }

        let computedWidth: CGFloat
        if target.auxLeftWidth > 0 && target.auxRightWidth > 0 {
            let gap = target.frame.width - target.auxLeftWidth - target.auxRightWidth
            computedWidth = gap >= minimumNotchWidth ? gap : fallbackNotchWidth
        } else {
            computedWidth = fallbackNotchWidth
        }

        let notchHeight = target.safeAreaTop
        let notchX = target.frame.minX + ((target.frame.width - computedWidth) / 2.0).rounded()
        let notchY = target.frame.maxY - notchHeight
        let rect = CGRect(x: notchX, y: notchY, width: computedWidth, height: notchHeight)
        return NotchGeometry(screenID: target.id, screenFrame: target.frame, notchRect: rect)
    }

    @MainActor
    public static func currentDescriptors() -> [ScreenDescriptor] {
        NSScreen.screens.map { screen in
            let number = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
            let isBuiltIn = number != 0 ? CGDisplayIsBuiltin(number) != 0 : false
            return ScreenDescriptor(
                id: number,
                name: screen.localizedName,
                frame: screen.frame,
                safeAreaTop: screen.safeAreaInsets.top,
                auxLeftWidth: screen.auxiliaryTopLeftArea?.width ?? 0,
                auxRightWidth: screen.auxiliaryTopRightArea?.width ?? 0,
                isBuiltIn: isBuiltIn
            )
        }
    }

    @MainActor
    public static func detectCurrentNotch() -> NotchGeometry? {
        detectNotch(from: currentDescriptors())
    }
}
