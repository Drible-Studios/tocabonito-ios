// TocaBonito/Presentation/Theme/ThemeProvider.swift
import SwiftUI

@Observable @MainActor
final class ThemeProvider {
    private static let storageKey = "tocabonito_selected_theme"

    enum AppTheme: String, CaseIterable, Identifiable {
        case canarinho
        case selecaoAzul
        case jogaBonito
        case darkFlix

        var id: String { rawValue }

        var palette: ThemePalette {
            switch self {
            case .canarinho: .canarinho
            case .selecaoAzul: .selecaoAzul
            case .jogaBonito: .jogaBonito
            case .darkFlix: .darkFlix
            }
        }

        var displayName: String {
            switch self {
            case .canarinho: "Canarinho"
            case .selecaoAzul: "Seleção Azul"
            case .jogaBonito: "Joga Bonito"
            case .darkFlix: "DarkFlix"
            }
        }
    }

    var selected: AppTheme {
        didSet {
            UserDefaults.standard.set(selected.rawValue, forKey: Self.storageKey)
        }
    }

    var colors: ThemePalette { selected.palette }
    var colorScheme: ColorScheme { colors.colorScheme }

    init() {
        let stored = UserDefaults.standard.string(forKey: Self.storageKey) ?? ""
        self.selected = AppTheme(rawValue: stored) ?? .canarinho
    }
}
