import Foundation
import Observation
import ServiceManagement

public enum ElasticityPreset: String, CaseIterable, Sendable, Codable, Identifiable {
    case off
    case subtle
    case balanced
    case fluid

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .off: return L10n.s("Kapalı", "Off")
        case .subtle: return L10n.s("Hafif", "Subtle")
        case .balanced: return L10n.s("Dengeli", "Balanced")
        case .fluid: return L10n.s("Akışkan", "Fluid")
        }
    }

    public var multiplier: CGFloat {
        switch self {
        case .off: return 0.0
        case .subtle: return 0.55
        case .balanced: return 1.0
        case .fluid: return 1.35
        }
    }
}

public enum RimGlowStyle: String, CaseIterable, Sendable, Codable, Identifiable {
    case dynamic
    case pureWhite
    case off

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dynamic: return L10n.s("Dinamik", "Dynamic")
        case .pureWhite: return L10n.s("Saf Beyaz", "Pure White")
        case .off: return L10n.s("Kapalı", "Off")
        }
    }
}

public enum AmbientPillStyle: String, CaseIterable, Sendable, Codable, Identifiable {
    case belowNotch
    case sideWings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .belowNotch: return L10n.s("Çentik Altı (Menüyü Kapatmaz)", "Below Notch (Zero Overlap)")
        case .sideWings: return L10n.s("Yan Kanatlar (Otomatik Çekilir)", "Side Wings (Auto-Retract)")
        }
    }

    public var compactTitle: String {
        switch self {
        case .belowNotch: return L10n.s("Çentik Altı", "Below Notch")
        case .sideWings: return L10n.s("Yan Kanatlar", "Side Wings")
        }
    }
}

@MainActor
@Observable
public final class AppSettings {
    public static let defaultActiveTabs: [NotchTab] = [.home, .shelf, .mirror, .calendar]

    private let defaults: UserDefaults

    public var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Keys.language)
            L10n.setLanguage(language)
        }
    }
    public var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding) }
    }
    public var showAmbientMediaPill: Bool {
        didSet { defaults.set(showAmbientMediaPill, forKey: Keys.showAmbientMediaPill) }
    }
    public var ambientPillStyle: AmbientPillStyle {
        didSet { defaults.set(ambientPillStyle.rawValue, forKey: Keys.ambientPillStyle) }
    }
    public var enableFullScreenProtection: Bool {
        didSet { defaults.set(enableFullScreenProtection, forKey: Keys.enableFullScreenProtection) }
    }
    public var hoverOpenDelayMs: Int {
        didSet { defaults.set(hoverOpenDelayMs, forKey: Keys.hoverOpenDelayMs) }
    }
    public var hoverCloseDelayMs: Int {
        didSet { defaults.set(hoverCloseDelayMs, forKey: Keys.hoverCloseDelayMs) }
    }
    public var elasticityPreset: ElasticityPreset {
        didSet { defaults.set(elasticityPreset.rawValue, forKey: Keys.elasticityPreset) }
    }
    public var rimGlowStyle: RimGlowStyle {
        didSet { defaults.set(rimGlowStyle.rawValue, forKey: Keys.rimGlowStyle) }
    }
    public var pinnedTabs: [NotchTab] {
        didSet {
            let sanitized = Self.sanitizeTabs(pinnedTabs)
            if sanitized != pinnedTabs {
                pinnedTabs = sanitized
                return
            }
            defaults.set(sanitized.map(\.rawValue), forKey: Keys.pinnedTabs)
        }
    }

    public var enableSystemHUD: Bool {
        didSet { defaults.set(enableSystemHUD, forKey: Keys.enableSystemHUD) }
    }
    public var enableLiveActivity: Bool {
        didSet { defaults.set(enableLiveActivity, forKey: Keys.enableLiveActivity) }
    }
    public var pinnedShortcuts: [String] {
        didSet { defaults.set(pinnedShortcuts, forKey: Keys.pinnedShortcuts) }
    }
    public var launchAtLogin: Bool {
        didSet { Self.applyLaunchAtLogin(launchAtLogin) }
    }

    private enum Keys {
        static let language = "nf.language"
        static let hasCompletedOnboarding = "nf.hasCompletedOnboarding"
        static let showAmbientMediaPill = "nf.showAmbientMediaPill"
        static let ambientPillStyle = "nf.ambientPillStyle"
        static let enableFullScreenProtection = "nf.enableFullScreenProtection"
        static let hoverOpenDelayMs = "nf.hoverOpenDelayMs"
        static let hoverCloseDelayMs = "nf.hoverCloseDelayMs"
        static let elasticityPreset = "nf.elasticityPreset"
        static let rimGlowStyle = "nf.rimGlowStyle"
        static let pinnedTabs = "nf.pinnedTabsV2"
        static let enableSystemHUD = "nf.enableSystemHUD"
        static let enableLiveActivity = "nf.enableLiveActivity"
        static let pinnedShortcuts = "nf.pinnedShortcuts"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loadedLanguage = defaults.string(forKey: Keys.language)
            .flatMap(AppLanguage.init(rawValue:)) ?? .system
        self.language = loadedLanguage
        L10n.setLanguage(loadedLanguage)
        self.hasCompletedOnboarding = defaults.object(forKey: Keys.hasCompletedOnboarding) as? Bool ?? false
        self.showAmbientMediaPill = defaults.object(forKey: Keys.showAmbientMediaPill) as? Bool ?? true
        self.ambientPillStyle = defaults.string(forKey: Keys.ambientPillStyle)
            .flatMap(AmbientPillStyle.init(rawValue:)) ?? .belowNotch
        self.enableFullScreenProtection = defaults.object(forKey: Keys.enableFullScreenProtection) as? Bool ?? true
        let openMs = defaults.integer(forKey: Keys.hoverOpenDelayMs)
        self.hoverOpenDelayMs = openMs > 0 ? openMs : 160
        let closeMs = defaults.integer(forKey: Keys.hoverCloseDelayMs)
        self.hoverCloseDelayMs = closeMs > 0 ? closeMs : 220

        self.elasticityPreset = defaults.string(forKey: Keys.elasticityPreset)
            .flatMap(ElasticityPreset.init(rawValue:)) ?? .balanced
        self.rimGlowStyle = defaults.string(forKey: Keys.rimGlowStyle)
            .flatMap(RimGlowStyle.init(rawValue:)) ?? .dynamic

        if let rawTabs = defaults.stringArray(forKey: Keys.pinnedTabs) {
            let parsed = rawTabs.compactMap(NotchTab.init(rawValue:))
            self.pinnedTabs = Self.sanitizeTabs(parsed)
        } else {
            self.pinnedTabs = Self.defaultActiveTabs
        }

        self.enableSystemHUD = defaults.object(forKey: Keys.enableSystemHUD) as? Bool ?? true
        self.enableLiveActivity = defaults.object(forKey: Keys.enableLiveActivity) as? Bool ?? true
        self.pinnedShortcuts = defaults.stringArray(forKey: Keys.pinnedShortcuts) ?? []
        self.launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }

    public func isTabEnabled(_ tab: NotchTab) -> Bool {
        pinnedTabs.contains(tab)
    }

    public func toggleTab(_ tab: NotchTab) {
        if let idx = pinnedTabs.firstIndex(of: tab) {
            if pinnedTabs.count > 1 {
                pinnedTabs.remove(at: idx)
            }
        } else {
            var next = pinnedTabs
            next.append(tab)
            pinnedTabs = next
        }
    }

    public func moveTab(_ tab: NotchTab, direction: Int) {
        guard let idx = pinnedTabs.firstIndex(of: tab) else { return }
        let target = idx + direction
        guard target >= 0 && target < pinnedTabs.count else { return }
        var copy = pinnedTabs
        copy.swapAt(idx, target)
        pinnedTabs = copy
    }

    /// Splits active tabs symmetrically across Left and Right wings, accounting for the Settings gear on the right wing!
    public var wingSplit: (left: [NotchTab], right: [NotchTab]) {
        Self.splitTabsAcrossWings(pinnedTabs)
    }

    public static func splitTabsAcrossWings(_ tabs: [NotchTab]) -> (left: [NotchTab], right: [NotchTab]) {
        let clean = sanitizeTabs(tabs)
        // Right wing also carries 1 Settings gear icon, so left takes floor((N + 1) / 2)
        // to keep visual weight balanced within ±1 icon across both wings.
        let leftCount = min(clean.count, max(1, (clean.count + 1) / 2))
        let left = Array(clean.prefix(leftCount))
        let right = Array(clean.dropFirst(leftCount))
        return (left, right)
    }

    public static func sanitizeTabs(_ tabs: [NotchTab]) -> [NotchTab] {
        var unique: [NotchTab] = []
        for tab in tabs where !unique.contains(tab) {
            unique.append(tab)
        }
        return unique.isEmpty ? defaultActiveTabs : unique
    }

    private static func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Ad-hoc unsigned dev builds outside /Applications may decline SMAppService; fail gracefully
        }
    }
}
