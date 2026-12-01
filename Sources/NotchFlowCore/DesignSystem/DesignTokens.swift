import Observation
import SwiftUI

/// Single source of truth for NotchFlow's Studio Obsidian + Luminous Glass design system.
/// Shared across every notch module, Peek HUD, Onboarding, and Settings.
public enum NotchTheme {
    // MARK: - Semantic Luminous Accent Palette
    public enum Accent {
        public static let cyan = Color(red: 0.22, green: 0.78, blue: 1.00)
        public static let blue = Color(red: 0.29, green: 0.64, blue: 1.00)
        public static let indigo = Color(red: 0.56, green: 0.48, blue: 1.00)
        public static let amber = Color(red: 1.00, green: 0.64, blue: 0.18)
        public static let emerald = Color(red: 0.20, green: 0.83, blue: 0.58)
        public static let crimson = Color(red: 1.00, green: 0.35, blue: 0.38)
        public static let rose = Color(red: 0.98, green: 0.28, blue: 0.46)
        public static let spotify = Color(red: 0.12, green: 0.84, blue: 0.38)
        public static let ice = Color(red: 0.70, green: 0.93, blue: 1.00)
        public static let ringLight = Color(red: 1.00, green: 0.95, blue: 0.86)
    }

    // MARK: - Surface & Ink Hierarchy
    public enum Surface {
        public static let obsidian = Color.black
        public static let cardTopFill = Color.white.opacity(0.095)
        public static let cardBottomFill = Color.white.opacity(0.055)
        public static let cardFill = Color.white.opacity(0.075)
        public static let cardStroke = Color.white.opacity(0.11)
        public static let cardTopStroke = Color.white.opacity(0.17)
        public static let cardBottomStroke = Color.white.opacity(0.05)
        public static let subtleFill = Color.white.opacity(0.045)
        public static let subtleStroke = Color.white.opacity(0.08)
        public static let elevatedFill = Color.white.opacity(0.13)
        public static let elevatedStroke = Color.white.opacity(0.18)
        public static let hairline = Color.white.opacity(0.15)
        public static let strokeWidth: CGFloat = 0.65
    }

    public enum Ink {
        public static let primary = Color.white
        public static let secondary = Color.white.opacity(0.68)
        public static let tertiary = Color.white.opacity(0.48)
        public static let muted = Color.white.opacity(0.34)
    }

    // MARK: - Corner Radii
    public enum Radius {
        public static let card: CGFloat = 13
        public static let row: CGFloat = 10
        public static let compact: CGFloat = 8
        public static let artwork: CGFloat = 20
        public static let preview: CGFloat = 16
    }

    // MARK: - Unified Module Layout Spacing
    public enum Padding {
        public static let horizontal: CGFloat = 16
        public static let top: CGFloat = 8
        public static let bottom: CGFloat = 14
        public static let sectionGap: CGFloat = 8
        public static let itemGap: CGFloat = 8
    }

    // MARK: - Unified Typography Scale
    public enum Typography {
        public static let heroTitle = Font.system(size: 14.5, weight: .semibold)
        public static let sectionHeader = Font.system(size: 11, weight: .semibold)
        public static let cardTitle = Font.system(size: 12, weight: .semibold)
        public static let body = Font.system(size: 11.5, weight: .medium)
        public static let caption = Font.system(size: 10.5, weight: .medium)
        public static let micro = Font.system(size: 9.5, weight: .semibold)
        public static let mono = Font.system(size: 11, weight: .semibold, design: .monospaced)
        public static let timerHero = Font.system(size: 36, weight: .bold, design: .rounded)
        public static let dateHero = Font.system(size: 28, weight: .bold, design: .rounded)
    }
}

// MARK: - Hover State Helper (Avoids @State macro for CommandLineTools compatibility)

@MainActor
@Observable
public final class HoverTrackingState {
    public var isHovered: Bool = false
    public init() {}
}

// MARK: - Reusable Unified Studio Primitives

/// Razor-thin vertical hairline divider separating dual-column studio modules (Focus, Shelf, Calendar).
public struct NotchVerticalDivider: View {
    public let height: CGFloat

    public init(height: CGFloat = 104) {
        self.height = height
    }

    public var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.02),
                        NotchTheme.Surface.hairline,
                        NotchTheme.Surface.hairline,
                        Color.white.opacity(0.02)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 1, height: height)
    }
}

/// DynamicLake-inspired tactile circular icon control with smooth hover halo bloom and spring press feedback.
public struct NotchCircleControlButton: View {
    public let systemName: String
    public let iconSize: CGFloat
    public let diameter: CGFloat
    public let prominent: Bool
    public let tint: Color
    public let action: () -> Void

    private let hover = HoverTrackingState()

    public init(
        systemName: String,
        iconSize: CGFloat = 14,
        diameter: CGFloat = 32,
        prominent: Bool = false,
        tint: Color = .white,
        action: @escaping () -> Void
    ) {
        self.systemName = systemName
        self.iconSize = iconSize
        self.diameter = diameter
        self.prominent = prominent
        self.tint = tint
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(prominent ? .white : (hover.isHovered ? .white : tint.opacity(0.88)))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: diameter, height: diameter)
                .background {
                    if prominent {
                        Circle()
                            .fill(tint == .white ? Color.white.opacity(hover.isHovered ? 0.22 : 0.16) : tint.opacity(hover.isHovered ? 0.96 : 0.86))
                            .overlay(
                                Circle().stroke(
                                    Color.white.opacity(hover.isHovered ? 0.30 : 0.18),
                                    lineWidth: NotchTheme.Surface.strokeWidth
                                )
                            )
                            .shadow(
                                color: (tint == .white ? Color.clear : tint.opacity(hover.isHovered ? 0.45 : 0.25)),
                                radius: 8,
                                y: 2
                            )
                    } else {
                        Circle()
                            .fill(Color.white.opacity(hover.isHovered ? 0.14 : 0.0))
                            .overlay(
                                Circle().stroke(
                                    Color.white.opacity(hover.isHovered ? 0.16 : 0.0),
                                    lineWidth: NotchTheme.Surface.strokeWidth
                                )
                            )
                    }
                }
                .scaleEffect(hover.isHovered ? 1.06 : 1.0)
                .contentShape(Circle())
        }
        .buttonStyle(NotchInteractiveButtonStyle(pressedScale: 0.88))
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
    }
}

/// Standardized section header bar used inside Notch modules.
public struct NotchSectionHeader<Trailing: View>: View {
    public let icon: String
    public let accent: Color
    public let title: String
    @ViewBuilder public let trailing: () -> Trailing

    public init(
        icon: String,
        accent: Color = NotchTheme.Ink.secondary,
        title: String,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.icon = icon
        self.accent = accent
        self.title = title
        self.trailing = trailing
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(accent)
            Text(title)
                .font(NotchTheme.Typography.sectionHeader)
                .foregroundStyle(NotchTheme.Ink.secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            trailing()
        }
    }
}

public extension NotchSectionHeader where Trailing == EmptyView {
    init(icon: String, accent: Color = NotchTheme.Ink.secondary, title: String) {
        self.init(icon: icon, accent: accent, title: title) { EmptyView() }
    }
}

/// Consistent pill button used across all notch views.
public struct NotchPillButton: View {
    public enum Tone {
        case neutral
        case tinted(Color)
        case solid(Color)
        case destructive
    }

    public let title: String
    public let systemImage: String?
    public let tone: Tone
    public let compact: Bool
    public let action: () -> Void

    private let hover = HoverTrackingState()

    public init(
        _ title: String,
        systemImage: String? = nil,
        tone: Tone = .neutral,
        compact: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tone = tone
        self.compact = compact
        self.action = action
    }

    private var foreground: Color {
        switch tone {
        case .neutral: return hover.isHovered ? NotchTheme.Ink.primary : NotchTheme.Ink.secondary
        case .tinted(let c): return c
        case .solid: return .white
        case .destructive: return NotchTheme.Accent.crimson
        }
    }

    private var fill: Color {
        switch tone {
        case .neutral: return Color.white.opacity(hover.isHovered ? 0.13 : 0.08)
        case .tinted(let c): return c.opacity(hover.isHovered ? 0.24 : 0.16)
        case .solid(let c): return c.opacity(hover.isHovered ? 0.96 : 0.86)
        case .destructive: return NotchTheme.Accent.crimson.opacity(hover.isHovered ? 0.25 : 0.17)
        }
    }

    private var stroke: Color {
        switch tone {
        case .neutral: return Color.white.opacity(hover.isHovered ? 0.18 : 0.10)
        case .tinted(let c): return c.opacity(0.38)
        case .solid: return Color.white.opacity(0.24)
        case .destructive: return NotchTheme.Accent.crimson.opacity(0.40)
        }
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: compact ? 9.5 : 10.5, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: compact ? 10 : 11, weight: .semibold))
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, compact ? 9 : 12)
            .frame(height: compact ? 23 : 27)
            .background(
                Capsule()
                    .fill(fill)
                    .overlay(Capsule().stroke(stroke, lineWidth: NotchTheme.Surface.strokeWidth))
            )
            .contentShape(Capsule())
        }
        .buttonStyle(NotchInteractiveButtonStyle())
        .onHover { inside in
            withAnimation(AnimationTokens.hoverMicro) {
                hover.isHovered = inside
            }
        }
    }
}

/// Top-lit dark obsidian glass card modifier shared across all notch views.
public struct NotchCardModifier: ViewModifier {
    public let cornerRadius: CGFloat
    public let accent: Color?
    public let isActive: Bool
    public let isHovered: Bool

    public func body(content: Content) -> some View {
        let baseGrad = LinearGradient(
            colors: isActive && accent != nil
                ? [accent!.opacity(isHovered ? 0.22 : 0.17), accent!.opacity(0.09)]
                : [
                    Color.white.opacity(isHovered ? 0.12 : 0.085),
                    Color.white.opacity(isHovered ? 0.075 : 0.050)
                ],
            startPoint: .top,
            endPoint: .bottom
        )
        let borderGrad = LinearGradient(
            colors: isActive && accent != nil
                ? [accent!.opacity(0.55), accent!.opacity(0.22)]
                : [
                    Color.white.opacity(isHovered ? 0.24 : 0.15),
                    Color.white.opacity(0.05)
                ],
            startPoint: .top,
            endPoint: .bottom
        )

        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(baseGrad)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(borderGrad, lineWidth: NotchTheme.Surface.strokeWidth)
                    )
            )
    }
}

public extension View {
    func notchCard(
        cornerRadius: CGFloat = NotchTheme.Radius.card,
        accent: Color? = nil,
        isActive: Bool = false,
        isHovered: Bool = false
    ) -> some View {
        modifier(NotchCardModifier(cornerRadius: cornerRadius, accent: accent, isActive: isActive, isHovered: isHovered))
    }

    func notchModulePadding() -> some View {
        padding(.horizontal, NotchTheme.Padding.horizontal)
            .padding(.top, NotchTheme.Padding.top)
            .padding(.bottom, NotchTheme.Padding.bottom)
    }
}
