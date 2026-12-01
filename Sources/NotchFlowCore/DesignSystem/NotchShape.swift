import CoreGraphics
import SwiftUI

/// Animatable asymmetric deformation parameters for liquid, magnetic cursor-reactive notch elasticity.
/// The top hardware bezel (`y = 0...topR`) ALWAYS stays locked so the notch never detaches from the screen edge.
public struct LiquidDeformation: Equatable, Sendable {
    public var leftPullX: CGFloat
    public var leftPullY: CGFloat
    public var rightPullX: CGFloat
    public var rightPullY: CGFloat
    public var bottomSag: CGFloat
    public var leftBulge: CGFloat
    public var rightBulge: CGFloat
    public var leftCornerBoost: CGFloat
    public var rightCornerBoost: CGFloat
    public var focusX: CGFloat
    public var cursorUnitX: CGFloat
    public var cursorUnitY: CGFloat
    public var glowIntensity: CGFloat

    public static let zero = LiquidDeformation(
        leftPullX: 0,
        leftPullY: 0,
        rightPullX: 0,
        rightPullY: 0,
        bottomSag: 0,
        leftBulge: 0,
        rightBulge: 0,
        leftCornerBoost: 0,
        rightCornerBoost: 0,
        focusX: 0,
        cursorUnitX: 0.5,
        cursorUnitY: 0.5,
        glowIntensity: 0
    )

    public init(
        leftPullX: CGFloat = 0,
        leftPullY: CGFloat = 0,
        rightPullX: CGFloat = 0,
        rightPullY: CGFloat = 0,
        bottomSag: CGFloat = 0,
        leftBulge: CGFloat = 0,
        rightBulge: CGFloat = 0,
        leftCornerBoost: CGFloat = 0,
        rightCornerBoost: CGFloat = 0,
        focusX: CGFloat = 0,
        cursorUnitX: CGFloat = 0.5,
        cursorUnitY: CGFloat = 0.5,
        glowIntensity: CGFloat = 0
    ) {
        self.leftPullX = leftPullX
        self.leftPullY = leftPullY
        self.rightPullX = rightPullX
        self.rightPullY = rightPullY
        self.bottomSag = bottomSag
        self.leftBulge = leftBulge
        self.rightBulge = rightBulge
        self.leftCornerBoost = leftCornerBoost
        self.rightCornerBoost = rightCornerBoost
        self.focusX = focusX
        self.cursorUnitX = cursorUnitX
        self.cursorUnitY = cursorUnitY
        self.glowIntensity = glowIntensity
    }
}

/// Pure, unit-testable liquid magnetic field math translating pointer coordinates into organic corner/edge elasticity.
public enum LiquidPhysics {
    private static func clamp(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
        min(max(v, lo), hi)
    }

    private static func smoothstep(_ edge0: CGFloat, _ edge1: CGFloat, _ x: CGFloat) -> CGFloat {
        let t = clamp((x - edge0) / max(0.0001, edge1 - edge0), 0, 1)
        return t * t * (3 - 2 * t)
    }

    public static func deformation(
        nx rawNX: CGFloat,
        ny rawNY: CGFloat,
        outsideDistance: CGFloat,
        phase: NotchPhase,
        intensityMultiplier: CGFloat = 1.0
    ) -> LiquidDeformation {
        guard outsideDistance <= 52 else { return .zero }

        let nx = clamp(rawNX, -1.25, 1.25)
        let ny = clamp(rawNY, 0.0, 1.35)

        let sigma: CGFloat = 32.0
        let pMask: CGFloat = outsideDistance <= 0
            ? 1.0
            : exp(-(outsideDistance * outsideDistance) / (2.0 * sigma * sigma))

        switch phase {
        case .hidden:
            return .zero

        case .idle, .ambient, .peek:
            // Keep compact hardware-fused pills 100% undistorted (zero warp/kink),
            // while still exposing smooth cursor-tracking corner glow & border emphasis!
            return LiquidDeformation(
                leftPullX: 0,
                leftPullY: 0,
                rightPullX: 0,
                rightPullY: 0,
                bottomSag: 0,
                leftBulge: 0,
                rightBulge: 0,
                leftCornerBoost: 0,
                rightCornerBoost: 0,
                focusX: clamp(nx, -1, 1),
                cursorUnitX: clamp((nx + 1.0) * 0.5, 0.03, 0.97),
                cursorUnitY: clamp(ny, 0.12, 0.98),
                glowIntensity: clamp(pMask, 0, 1)
            )

        case .expanded, .dropZone:
            guard intensityMultiplier > 0.01 else {
                return LiquidDeformation(
                    focusX: clamp(nx, -1, 1),
                    cursorUnitX: clamp((nx + 1.0) * 0.5, 0.04, 0.96),
                    cursorUnitY: clamp(ny, 0.08, 0.98),
                    glowIntensity: clamp(pMask * smoothstep(0.05, 0.42, ny), 0, 1)
                )
            }

            let isDrop = (phase == .dropZone)
            let maxDX: CGFloat = (isDrop ? 9.5 : 8.5) * intensityMultiplier
            let maxDY: CGFloat = (isDrop ? 11.5 : 10.5) * intensityMultiplier
            let counterPull: CGFloat = (isDrop ? 1.6 : 1.5) * intensityMultiplier
            let maxSag: CGFloat = (isDrop ? 5.5 : 4.5) * intensityMultiplier
            let maxBulge: CGFloat = (isDrop ? 4.5 : 4.0) * intensityMultiplier

            // Keep top icon wing bar calm near the hardware bezel
            let vMask = smoothstep(0.18, 0.90, ny)

            let leftMag = pow(clamp(-nx, 0, 1.2), 1.2)
            let rightMag = pow(clamp(nx, 0, 1.2), 1.2)

            let wBL = clamp(leftMag * vMask * pMask, 0, 1.15)
            let wBR = clamp(rightMag * vMask * pMask, 0, 1.15)
            let centerHoriz = 1.0 - min(1.0, abs(nx) * 0.85)
            let wBC = clamp(centerHoriz * smoothstep(0.42, 1.0, ny) * pMask, 0, 1.15)

            let midMask = smoothstep(0.16, 0.62, ny)
            let leftBulge = maxBulge * clamp(leftMag * midMask * pMask, 0, 1.1)
            let rightBulge = maxBulge * clamp(rightMag * midMask * pMask, 0, 1.1)

            // Volume-conserving squash & stretch
            let leftPullX = -maxDX * wBL
            let leftPullY = maxDY * wBL - counterPull * wBR
            let rightPullX = maxDX * wBR
            let rightPullY = maxDY * wBR - counterPull * wBL

            let bottomSag = maxSag * (wBC + 0.35 * max(wBL, wBR))

            return LiquidDeformation(
                leftPullX: leftPullX,
                leftPullY: leftPullY,
                rightPullX: rightPullX,
                rightPullY: rightPullY,
                bottomSag: bottomSag,
                leftBulge: leftBulge,
                rightBulge: rightBulge,
                leftCornerBoost: 4.5 * wBL,
                rightCornerBoost: 4.5 * wBR,
                focusX: clamp(nx, -1, 1),
                cursorUnitX: clamp((nx + 1.0) * 0.5, 0.04, 0.96),
                cursorUnitY: clamp(ny, 0.08, 0.98),
                glowIntensity: clamp(pMask * smoothstep(0.05, 0.42, ny), 0, 1)
            )
        }
    }

    public static func deformation(
        screenPointer: CGPoint,
        visibleScreenRect: CGRect,
        phase: NotchPhase,
        intensityMultiplier: CGFloat = 1.0
    ) -> LiquidDeformation {
        guard visibleScreenRect.width > 1, visibleScreenRect.height > 1 else { return .zero }

        let dxOut = max(visibleScreenRect.minX - screenPointer.x, max(0, screenPointer.x - visibleScreenRect.maxX))
        let dyOut = max(visibleScreenRect.minY - screenPointer.y, max(0, screenPointer.y - visibleScreenRect.maxY))
        let outsideDist = hypot(dxOut, dyOut)

        let nx = (screenPointer.x - visibleScreenRect.midX) / (visibleScreenRect.width * 0.5)
        let ny = (visibleScreenRect.maxY - screenPointer.y) / visibleScreenRect.height

        return deformation(
            nx: nx,
            ny: ny,
            outsideDistance: outsideDist,
            phase: phase,
            intensityMultiplier: intensityMultiplier
        )
    }
}

/// Shared C1-continuous elastic Bézier path builder used by both closed `NotchShape` (fill/clip)
/// and open `NotchBorderShape` (balanced full-perimeter border without top bezel line).
/// Every segment join enforces exact tangent continuity (zero kinks, dents, or broken corner radii).
private func buildNotchPath(
    in rect: CGRect,
    topCornerRadius: CGFloat,
    bottomCornerRadius: CGFloat,
    leftPullX: CGFloat,
    leftPullY: CGFloat,
    rightPullX: CGFloat,
    rightPullY: CGFloat,
    bottomSag: CGFloat,
    leftBulge _: CGFloat,
    rightBulge _: CGFloat,
    leftCornerBoost _: CGFloat,
    rightCornerBoost _: CGFloat,
    focusX: CGFloat,
    openTopForBorder: Bool
) -> Path {
    let kEar: CGFloat = 0.55228475
    let kCorner: CGFloat = 0.58

    let topR = min(topCornerRadius, rect.width / 4, rect.height * 0.42)
    let topY = rect.minY + topR
    let leftWallX = rect.minX + topR
    let rightWallX = rect.maxX - topR

    let blCornerX = leftWallX + leftPullX
    let blCornerY = rect.maxY + leftPullY
    let brCornerX = rightWallX + rightPullX
    let brCornerY = rect.maxY + rightPullY

    let leftAvailH = max(8, blCornerY - topY)
    let rightAvailH = max(8, brCornerY - topY)
    let bottomTotalW = max(20, brCornerX - blCornerX)

    // Smoothly derive corner softness directly from animated pull values so radii never jump or break.
    let baseBottomR = min(bottomCornerRadius, bottomTotalW * 0.42)
    let leftR = min(baseBottomR + abs(leftPullX) * 0.25, leftAvailH * 0.65, bottomTotalW * 0.42)
    let rightR = min(baseBottomR + abs(rightPullX) * 0.25, rightAvailH * 0.65, bottomTotalW * 0.42)

    let leftWallEndY = blCornerY - leftR
    let rightWallEndY = brCornerY - rightR

    var path = Path()

    if openTopForBorder {
        // Start right at the concave ear exit so no hairline is ever drawn along y = 0 hardware bezel.
        path.move(to: CGPoint(x: leftWallX, y: topY))
    } else {
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: leftWallX, y: topY),
            control1: CGPoint(x: rect.minX + topR * kEar, y: rect.minY),
            control2: CGPoint(x: leftWallX, y: rect.minY + topR * (1.0 - kEar))
        )
    }

    // Left wall: vertical tangent at both ends -> monotonic liquid flare with zero pinch/kink.
    let leftSpan = max(1, leftWallEndY - topY)
    path.addCurve(
        to: CGPoint(x: blCornerX, y: leftWallEndY),
        control1: CGPoint(x: leftWallX, y: topY + leftSpan * 0.48),
        control2: CGPoint(x: blCornerX, y: leftWallEndY - leftSpan * 0.48)
    )

    // Bottom-left continuous corner: vertical entry -> horizontal exit.
    let blBottomStart = CGPoint(x: blCornerX + leftR, y: blCornerY)
    path.addCurve(
        to: blBottomStart,
        control1: CGPoint(x: blCornerX, y: blCornerY - leftR * (1.0 - kCorner)),
        control2: CGPoint(x: blCornerX + leftR * (1.0 - kCorner), y: blCornerY)
    )

    // Bottom edge: split at sag apex with horizontal tangents at P2, apex, and P3 for 100% C1 smoothness.
    let brBottomEnd = CGPoint(x: brCornerX - rightR, y: brCornerY)
    let bottomSpanX = max(2, brBottomEnd.x - blBottomStart.x)
    let apexT = min(max(0.5 + focusX * 0.16, 0.34), 0.66)
    let apexX = blBottomStart.x + bottomSpanX * apexT
    let apexY = blCornerY + (brCornerY - blCornerY) * apexT + bottomSag
    let apex = CGPoint(x: apexX, y: apexY)

    let dx1 = max(1, apex.x - blBottomStart.x)
    path.addCurve(
        to: apex,
        control1: CGPoint(x: blBottomStart.x + dx1 * 0.46, y: blBottomStart.y),
        control2: CGPoint(x: apex.x - dx1 * 0.46, y: apex.y)
    )

    let dx2 = max(1, brBottomEnd.x - apex.x)
    path.addCurve(
        to: brBottomEnd,
        control1: CGPoint(x: apex.x + dx2 * 0.46, y: apex.y),
        control2: CGPoint(x: brBottomEnd.x - dx2 * 0.46, y: brBottomEnd.y)
    )

    // Bottom-right continuous corner: horizontal entry -> vertical upward exit.
    path.addCurve(
        to: CGPoint(x: brCornerX, y: rightWallEndY),
        control1: CGPoint(x: brCornerX - rightR * (1.0 - kCorner), y: brCornerY),
        control2: CGPoint(x: brCornerX, y: brCornerY - rightR * (1.0 - kCorner))
    )

    // Right wall: vertical tangent at both ends -> exact mirror of left wall.
    let rightSpan = max(1, rightWallEndY - topY)
    path.addCurve(
        to: CGPoint(x: rightWallX, y: topY),
        control1: CGPoint(x: brCornerX, y: rightWallEndY - rightSpan * 0.48),
        control2: CGPoint(x: rightWallX, y: topY + rightSpan * 0.48)
    )

    if !openTopForBorder {
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control1: CGPoint(x: rightWallX, y: rect.minY + topR * (1.0 - kEar)),
            control2: CGPoint(x: rect.maxX - topR * kEar, y: rect.minY)
        )
        path.closeSubpath()
    }

    return path
}

/// Seamless hardware-fused elastic Dynamic Island shape (closed path for fill and clip).
public struct NotchShape: Shape {
    public var topCornerRadius: CGFloat
    public var bottomCornerRadius: CGFloat
    public var leftPullX: CGFloat
    public var leftPullY: CGFloat
    public var rightPullX: CGFloat
    public var rightPullY: CGFloat
    public var bottomSag: CGFloat
    public var leftBulge: CGFloat
    public var rightBulge: CGFloat
    public var leftCornerBoost: CGFloat
    public var rightCornerBoost: CGFloat
    public var focusX: CGFloat

    public init(
        topCornerRadius: CGFloat = 14,
        bottomCornerRadius: CGFloat = 28,
        deformation: LiquidDeformation = .zero
    ) {
        self.topCornerRadius = topCornerRadius
        self.bottomCornerRadius = bottomCornerRadius
        self.leftPullX = deformation.leftPullX
        self.leftPullY = deformation.leftPullY
        self.rightPullX = deformation.rightPullX
        self.rightPullY = deformation.rightPullY
        self.bottomSag = deformation.bottomSag
        self.leftBulge = deformation.leftBulge
        self.rightBulge = deformation.rightBulge
        self.leftCornerBoost = deformation.leftCornerBoost
        self.rightCornerBoost = deformation.rightCornerBoost
        self.focusX = deformation.focusX
    }

    public var animatableData: AnimatablePair<
        AnimatablePair<CGFloat, CGFloat>,
        AnimatablePair<
            AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>>,
            AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>>
        >
    > {
        get {
            AnimatablePair(
                AnimatablePair(topCornerRadius, bottomCornerRadius),
                AnimatablePair(
                    AnimatablePair(
                        AnimatablePair(leftPullX, leftPullY),
                        AnimatablePair(rightPullX, rightPullY)
                    ),
                    AnimatablePair(
                        AnimatablePair(bottomSag, focusX),
                        AnimatablePair(leftBulge, rightBulge)
                    )
                )
            )
        }
        set {
            topCornerRadius = newValue.first.first
            bottomCornerRadius = newValue.first.second
            leftPullX = newValue.second.first.first.first
            leftPullY = newValue.second.first.first.second
            rightPullX = newValue.second.first.second.first
            rightPullY = newValue.second.first.second.second
            bottomSag = newValue.second.second.first.first
            focusX = newValue.second.second.first.second
            leftBulge = newValue.second.second.second.first
            rightBulge = newValue.second.second.second.second
        }
    }

    public func path(in rect: CGRect) -> Path {
        buildNotchPath(
            in: rect,
            topCornerRadius: topCornerRadius,
            bottomCornerRadius: bottomCornerRadius,
            leftPullX: leftPullX,
            leftPullY: leftPullY,
            rightPullX: rightPullX,
            rightPullY: rightPullY,
            bottomSag: bottomSag,
            leftBulge: leftBulge,
            rightBulge: rightBulge,
            leftCornerBoost: leftCornerBoost,
            rightCornerBoost: rightCornerBoost,
            focusX: focusX,
            openTopForBorder: false
        )
    }
}

/// Open perimeter border shape tracing left wall -> bottom-left -> bottom -> bottom-right -> right wall
/// identically to `NotchShape` so the border is 100% uniform, unbroken, and never clipped at the bottom edge.
public struct NotchBorderShape: Shape {
    public var topCornerRadius: CGFloat
    public var bottomCornerRadius: CGFloat
    public var leftPullX: CGFloat
    public var leftPullY: CGFloat
    public var rightPullX: CGFloat
    public var rightPullY: CGFloat
    public var bottomSag: CGFloat
    public var leftBulge: CGFloat
    public var rightBulge: CGFloat
    public var leftCornerBoost: CGFloat
    public var rightCornerBoost: CGFloat
    public var focusX: CGFloat

    public init(
        topCornerRadius: CGFloat = 14,
        bottomCornerRadius: CGFloat = 28,
        deformation: LiquidDeformation = .zero
    ) {
        self.topCornerRadius = topCornerRadius
        self.bottomCornerRadius = bottomCornerRadius
        self.leftPullX = deformation.leftPullX
        self.leftPullY = deformation.leftPullY
        self.rightPullX = deformation.rightPullX
        self.rightPullY = deformation.rightPullY
        self.bottomSag = deformation.bottomSag
        self.leftBulge = deformation.leftBulge
        self.rightBulge = deformation.rightBulge
        self.leftCornerBoost = deformation.leftCornerBoost
        self.rightCornerBoost = deformation.rightCornerBoost
        self.focusX = deformation.focusX
    }

    public var animatableData: AnimatablePair<
        AnimatablePair<CGFloat, CGFloat>,
        AnimatablePair<
            AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>>,
            AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>>
        >
    > {
        get {
            AnimatablePair(
                AnimatablePair(topCornerRadius, bottomCornerRadius),
                AnimatablePair(
                    AnimatablePair(
                        AnimatablePair(leftPullX, leftPullY),
                        AnimatablePair(rightPullX, rightPullY)
                    ),
                    AnimatablePair(
                        AnimatablePair(bottomSag, focusX),
                        AnimatablePair(leftBulge, rightBulge)
                    )
                )
            )
        }
        set {
            topCornerRadius = newValue.first.first
            bottomCornerRadius = newValue.first.second
            leftPullX = newValue.second.first.first.first
            leftPullY = newValue.second.first.first.second
            rightPullX = newValue.second.first.second.first
            rightPullY = newValue.second.first.second.second
            bottomSag = newValue.second.second.first.first
            focusX = newValue.second.second.first.second
            leftBulge = newValue.second.second.second.first
            rightBulge = newValue.second.second.second.second
        }
    }

    public func path(in rect: CGRect) -> Path {
        buildNotchPath(
            in: rect,
            topCornerRadius: topCornerRadius,
            bottomCornerRadius: bottomCornerRadius,
            leftPullX: leftPullX,
            leftPullY: leftPullY,
            rightPullX: rightPullX,
            rightPullY: rightPullY,
            bottomSag: bottomSag,
            leftBulge: leftBulge,
            rightBulge: rightBulge,
            leftCornerBoost: leftCornerBoost,
            rightCornerBoost: rightCornerBoost,
            focusX: focusX,
            openTopForBorder: true
        )
    }
}

public enum AnimationTokens {
    public static let expandSpring = Animation.spring(response: 0.40, dampingFraction: 0.76, blendDuration: 0.06)
    public static let collapseSpring = Animation.spring(response: 0.27, dampingFraction: 0.88, blendDuration: 0.05)
    public static let peekSpring = Animation.spring(response: 0.34, dampingFraction: 0.78, blendDuration: 0.04)
    public static let tabMorph = Animation.spring(response: 0.34, dampingFraction: 0.80, blendDuration: 0.05)
    public static let tabSwitch = Animation.spring(response: 0.30, dampingFraction: 0.82)
    public static let contentReveal = Animation.spring(response: 0.36, dampingFraction: 0.82)
    public static let hoverMicro = Animation.spring(response: 0.20, dampingFraction: 0.76)

    public static let liquidTrack = Animation.interactiveSpring(response: 0.22, dampingFraction: 0.66, blendDuration: 0.06)
    public static let liquidRelease = Animation.spring(response: 0.44, dampingFraction: 0.60, blendDuration: 0.08)
    public static let microPress = Animation.spring(response: 0.16, dampingFraction: 0.72)
}

/// Compact, balanced-wing iPhone Dynamic Island geometry.
/// Icons are distributed symmetrically across BOTH left and right wings (plus Settings gear on right),
/// keeping the island remarkably narrow even with all 7 modules enabled!
public enum NotchDimensions {
    public static let hostMaxSize = CGSize(width: 680, height: 320)
    public static let minimumExpandedWidth: CGFloat = 452
    public static let expandedTopCornerRadius: CGFloat = 14
    public static let dropZoneSize = CGSize(width: 344, height: 108)
    public static let peekSize = CGSize(width: 328, height: 46)
    public static let ambientExtraWidth: CGFloat = 76

    /// Computes exact symmetric expanded width from balanced left & right wing counts.
    public static func expandedWidth(
        notchWidth: CGFloat,
        leftTabs: [NotchTab],
        rightTabs: [NotchTab]
    ) -> CGFloat {
        let perIcon: CGFloat = 28
        let gap: CGFloat = 3

        let leftBadge: CGFloat = leftTabs.contains(.shelf) ? 15 : 0
        let leftReq = 16 + CGFloat(leftTabs.count) * perIcon + CGFloat(max(0, leftTabs.count - 1)) * gap + leftBadge

        // Right wing holds rightTabs + 1 Settings gear icon
        let rightItems = rightTabs.count + 1
        let rightBadge: CGFloat = rightTabs.contains(.shelf) ? 15 : 0
        let rightReq = 16 + CGFloat(rightItems) * perIcon + CGFloat(max(0, rightItems - 1)) * gap + rightBadge

        let maxWing = max(leftReq, rightReq)
        let centerClearance = max(notchWidth, 180) + 16
        let total = (expandedTopCornerRadius * 2) + centerClearance + (maxWing * 2)
        return max(minimumExpandedWidth, total.rounded(.up))
    }

    public static func expandedSize(
        for tab: NotchTab,
        headerHeight: CGFloat,
        notchWidth: CGFloat = 180,
        leftTabs: [NotchTab] = [.home, .shelf],
        rightTabs: [NotchTab] = [.mirror, .calendar]
    ) -> CGSize {
        let width = expandedWidth(notchWidth: notchWidth, leftTabs: leftTabs, rightTabs: rightTabs)
        switch tab {
        case .home:
            return CGSize(width: width, height: headerHeight + 148)
        case .mirror:
            return CGSize(width: width, height: headerHeight + 188)
        case .shelf:
            return CGSize(width: width, height: headerHeight + 148)
        case .focus:
            return CGSize(width: width, height: headerHeight + 148)
        case .tools:
            return CGSize(width: width, height: headerHeight + 148)
        case .clipboard:
            return CGSize(width: width, height: headerHeight + 150)
        case .calendar:
            return CGSize(width: width, height: headerHeight + 150)
        }
    }

    public static func headerWingWidth(
        notchWidth: CGFloat,
        leftTabs: [NotchTab],
        rightTabs: [NotchTab]
    ) -> CGFloat {
        let totalWidth = expandedWidth(notchWidth: notchWidth, leftTabs: leftTabs, rightTabs: rightTabs)
        let innerWallWidth = totalWidth - (expandedTopCornerRadius * 2)
        let centerClearance = max(notchWidth, 180) + 16
        return max(0, (innerWallWidth - centerClearance) / 2.0)
    }

    public static let expandedWidth: CGFloat = minimumExpandedWidth
    public static let expandedSize = CGSize(width: minimumExpandedWidth, height: 184)
}

/// Tactile Apple-style press micro-interaction button style for all notch controls.
public struct NotchInteractiveButtonStyle: ButtonStyle {
    public var pressedScale: CGFloat

    public init(pressedScale: CGFloat = 0.92) {
        self.pressedScale = pressedScale
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? 0.82 : 1.0)
            .animation(AnimationTokens.microPress, value: configuration.isPressed)
    }
}
