import Foundation
import Observation
import os

/// User-selectable app language with automatic macOS system locale detection.
public enum AppLanguage: String, CaseIterable, Sendable, Codable, Identifiable {
    case system
    case turkish
    case english

    public var id: String { rawValue }

    public var resolved: ResolvedLanguage {
        switch self {
        case .turkish: return .tr
        case .english: return .en
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return preferred.hasPrefix("tr") ? .tr : .en
        }
    }

    public func displayTitle(in lang: ResolvedLanguage) -> String {
        switch self {
        case .system: return lang == .tr ? "Sistem" : "System"
        case .turkish: return "Türkçe"
        case .english: return "English"
        }
    }
}

public enum ResolvedLanguage: String, Sendable, Equatable {
    case tr
    case en
}

/// Reactive observable localization store so switching Turkish <-> English refreshes all SwiftUI views instantly.
@MainActor
@Observable
public final class LocalizationStore {
    public static let shared = LocalizationStore()

    public private(set) var appLanguage: AppLanguage = .system
    public private(set) var resolved: ResolvedLanguage = AppLanguage.system.resolved

    private init() {}

    public func update(_ language: AppLanguage) {
        appLanguage = language
        resolved = language.resolved
    }
}

/// Thread-safe, zero-dependency bilingual (TR + EN) localization helper.
public enum L10n {
    private static let lock = OSAllocatedUnfairLock<ResolvedLanguage>(initialState: AppLanguage.system.resolved)

    public static var currentNonIsolated: ResolvedLanguage {
        lock.withLock { $0 }
    }

    @MainActor
    public static var current: ResolvedLanguage {
        LocalizationStore.shared.resolved
    }

    @MainActor
    public static func setLanguage(_ language: AppLanguage) {
        let resolved = language.resolved
        lock.withLock { $0 = resolved }
        LocalizationStore.shared.update(language)
    }

    /// Use inside SwiftUI views & @MainActor code — registers automatic @Observable refresh on language switch!
    @MainActor
    public static func t(_ tr: String, _ en: String) -> String {
        LocalizationStore.shared.resolved == .tr ? tr : en
    }

    /// Use inside nonisolated Sendable value types & unit tests.
    public static func s(_ tr: String, _ en: String, language: ResolvedLanguage? = nil) -> String {
        (language ?? currentNonIsolated) == .tr ? tr : en
    }
}
