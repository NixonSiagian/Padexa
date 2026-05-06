//
//  SubscriptionManager.swift
//  Padexa
//

import Combine
import Foundation

enum ProTheme: String, CaseIterable, Identifiable {
    case classic
    case neon
    case gold
    case minimal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Classic"
        case .neon: return "Neon"
        case .gold: return "Gold Pro"
        case .minimal: return "Minimal Pro"
        }
    }
}

@MainActor
final class SubscriptionManager: ObservableObject {
    private enum Keys {
        static let isProUser = "padexa.subscription.isProUser"
        static let theme = "padexa.subscription.theme"
    }

    @Published var isProUser: Bool
    @Published var selectedTheme: ProTheme

    init(defaults: UserDefaults = .standard) {
        isProUser = defaults.bool(forKey: Keys.isProUser)
        selectedTheme = ProTheme(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .classic
    }

    func subscribe() {
        isProUser = true
        persist()
    }

    func setTheme(_ theme: ProTheme) {
        guard isThemeAvailable(theme) else { return }
        selectedTheme = theme
        persist()
    }

    func isThemeAvailable(_ theme: ProTheme) -> Bool {
        switch theme {
        case .classic, .neon:
            return true
        case .gold, .minimal:
            return isProUser
        }
    }

    private func persist() {
        UserDefaults.standard.set(isProUser, forKey: Keys.isProUser)
        UserDefaults.standard.set(selectedTheme.rawValue, forKey: Keys.theme)
    }
}
