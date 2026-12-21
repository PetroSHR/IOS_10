import Combine
import Foundation
import SwiftUI

enum AppAccent: String, CaseIterable, Identifiable {
    case orange
    case blue
    case green

    var id: String { rawValue }

    var title: String {
        switch self {
        case .orange: "Помаранчевий"
        case .blue: "Синій"
        case .green: "Зелений"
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
        case .small: "Малий"
        case .medium: "Середній"
        case .large: "Великий"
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

    private static let accentKey = "chuckFactsAccent"
    private static let textSizeKey = "chuckFactsTextSize"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedAccent = defaults.string(forKey: Self.accentKey)
            .flatMap(AppAccent.init(rawValue:)) ?? .orange
        let savedTextSize = defaults.string(forKey: Self.textSizeKey)
            .flatMap(AppTextSize.init(rawValue:)) ?? .medium
        self.accent = savedAccent
        self.textSize = savedTextSize
    }
}
