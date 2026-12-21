import Combine
import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case ukrainian = "uk"
    case english = "en"

    var id: String { rawValue }
    var locale: Locale { Locale(identifier: rawValue) }
    var title: String { self == .ukrainian ? "Українська" : "English" }

    static let defaultsKey = "chuckFactsLanguage"

    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "uk") ?? .ukrainian
    }

    static func localized(_ key: String) -> String {
        guard let path = Bundle.main.path(forResource: current.rawValue, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return key
        }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }
}

enum AppAccent: String, CaseIterable, Identifiable {
    case orange
    case blue
    case green

    var id: String { rawValue }

    var title: String {
        switch self {
        case .orange: AppLanguage.localized("Помаранчевий")
        case .blue: AppLanguage.localized("Синій")
        case .green: AppLanguage.localized("Зелений")
        }
    }

    var color: Color {
        switch self {
        case .orange: .orange
        case .blue: .blue
        case .green: .green
        }
    }
}

enum AppTextSize: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: AppLanguage.localized("Малий")
        case .medium: AppLanguage.localized("Середній")
        case .large: AppLanguage.localized("Великий")
        }
    }

    var pointSize: CGFloat {
        switch self {
        case .small: 17
        case .medium: 21
        case .large: 25
        }
    }
}

@MainActor
final class AppSettingsStore: ObservableObject {
    @Published var accent: AppAccent {
        didSet { defaults.set(accent.rawValue, forKey: Self.accentKey) }
    }

    @Published var textSize: AppTextSize {
        didSet { defaults.set(textSize.rawValue, forKey: Self.textSizeKey) }
    }

    @Published var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: AppLanguage.defaultsKey) }
    }

    private static let accentKey = "chuckFactsAccent"
    private static let textSizeKey = "chuckFactsTextSize"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedAccent = defaults.string(forKey: Self.accentKey)
            .flatMap(AppAccent.init(rawValue:)) ?? .orange
        let savedTextSize = defaults.string(forKey: Self.textSizeKey)
            .flatMap(AppTextSize.init(rawValue:)) ?? .medium
        let savedLanguage = defaults.string(forKey: AppLanguage.defaultsKey)
            .flatMap(AppLanguage.init(rawValue:)) ?? .ukrainian
        self.accent = savedAccent
        self.textSize = savedTextSize
        self.language = savedLanguage
    }
}
