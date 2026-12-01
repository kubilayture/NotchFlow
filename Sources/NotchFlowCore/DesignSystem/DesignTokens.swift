import SwiftUI

/// Single source of truth for NotchFlow's Obsidian + Luminous Glass design system.
/// Shared across every notch module, Peek HUD, Onboarding, and Settings so every screen speaks one cohesive visual language.
public enum NotchTheme {
    // MARK: - Semantic Luminous Accent Palette
    public enum Accent {
        /// Primary brand & hover-left glow, Live Activity, links
        public static let cyan = Color(red: 0.22, green: 0.78, blue: 1.00)
        /// Primary interactive action (AirDrop, QR, Screenshot)
        public static let blue = Color(red: 0.24, green: 0.56, blue: 1.00)
        /// Hover-right glow, Appearance toggle, Vision AI magic actions
        public static let indigo = Color(red: 0.56, green: 0.48, blue: 1.00)
        /// Focus timer, Keep Awake, warm highlights
        public static let amber = Color(red: 1.00, green: 0.66, blue: 0.22)
        /// Live camera, Join Meeting, Battery charging, Success
        public static let emerald = Color(red: 0.22, green: 0.82, blue: 0.48)
        /// Calendar dot, Lock Screen, destructive stop
        public static let crimson = Color(red: 1.00, green: 0.34, blue: 0.36)
        /// Hover-center crisp highlight
        public static let ice = Color(red: 0.68, green: 0.92, blue: 1.00)
        /// Mirror soft ring light
        public static let ringLight = Color(red: 1.00, green: 0.95, blue: 0.86)
    }

    // MARK: - Surface & Ink Hierarchy
    public enum Surface {
        public static let obsidian = Color.black
        public static let cardFill = Color.white.opacity(0.075)
        public static let cardStroke = Color.white.opacity(0.10)
        public static let subtleFill = Color.white.opacity(0.05)
        public static let subtleStroke = Color.white.opacity(0.075)
        public static let elevatedFill = Color.white.opacity(0.12)
        public static let elevatedStroke = Color.white.opacity(0.16)
        public static let strokeWidth: CGFloat = 0.6
    }

    public enum Ink {
        public static let primary = Color.white
        public static let secondary = Color.white.opacity(0.68)
        public static let tertiary = Color.white.opacity(0.50)
        public static let muted = Color.white.opacity(0.38)
    }

    // MARK: - Corner Radii
    public enum Radius {
        public static let card: CGFloat = 12
        public static let row: CGFloat = 10
        public static let compact: CGFloat = 8
        public static let media: CGFloat = 12
        public static let preview: CGFloat = 15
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
        public static let heroTitle = Font.system(size: 14, weight: .semibold)
        public static let sectionHeader = Font.system(size: 11, weight: .semibold)
        public static let cardTitle = Font.system(size: 12, weight: .semibold)
        public static let body = Font.system(size: 11.5, weight: .medium)
        public static let caption = Font.system(size: 10, weight: .medium)
        public static let micro = Font.system(size: 9.5, weight: .semibold)
        public static let mono = Font.system(size: 11, weight: .semibold, design: .monospaced)
        public static let timerDisplay = Font.system(size: 18, weight: .bold, design: .rounded)
    }
}

// MARK: - Reusable Unified Notch UI Primitives

/// Standardized section header bar used inside Notch modules (Shelf, Clipboard, Calendar, QuickTools picker).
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

/// Consistent pill button used across all notch views (AirDrop, Clear, Join, QR, Back, Stop, etc.).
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
        case .neutral: return NotchTheme.Ink.secondary
        case .tinted(let c): return c
        case .solid: return .white
        case .destructive: return NotchTheme.Accent.crimson
        }
    }

    private var fill: Color {
        switch tone {
        case .neutral: return NotchTheme.Surface.cardFill
        case .tinted(let c): return c.opacity(0.18)
        case .solid(let c): return c.opacity(0.86)
        case .destructive: return NotchTheme.Accent.crimson.opacity(0.18)
        }
    }

    private var stroke: Color {
        switch tone {
        case .neutral: return NotchTheme.Surface.cardStroke
        case .tinted(let c): return c.opacity(0.36)
        case .solid: return Color.white.opacity(0.22)
        case .destructive: return NotchTheme.Accent.crimson.opacity(0.38)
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
    }
}

/// Standardized translucent glass card surface for all notch modules.
public struct NotchCardModifier: ViewModifier {
    public let cornerRadius: CGFloat
    public let accent: Color?
    public let isActive: Bool

    public func body(content: Content) -> some View {
        let fill: Color = (isActive && accent != nil)
            ? accent!.opacity(0.14)
            : NotchTheme.Surface.cardFill
        let stroke: Color = (isActive && accent != nil)
            ? accent!.opacity(0.45)
            : NotchTheme.Surface.cardStroke

        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(stroke, lineWidth: NotchTheme.Surface.strokeWidth)
                    )
            )
    }
}

public extension View {
    func notchCard(
        cornerRadius: CGFloat = NotchTheme.Radius.card,
        accent: Color? = nil,
        isActive: Bool = false
    ) -> some View {
        modifier(NotchCardModifier(cornerRadius: cornerRadius, accent: accent, isActive: isActive))
    }

    func notchModulePadding() -> some View {
        padding(.horizontal, NotchTheme.Padding.horizontal)
            .padding(.top, NotchTheme.Padding.top)
            .padding(.bottom, NotchTheme.Padding.bottom)
    }
}
