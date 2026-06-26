// TocaBonitoTests/Presentation/ThemeProviderTests.swift
import Testing
import SwiftUI
@testable import TocaBonito

@Suite("ThemeProvider", .serialized)
@MainActor
struct ThemeProviderTests {

    private let storageKey = "tocabonito_selected_theme"

    private func clearTheme() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    @Test func defaultsToCanarinhoWhenNoStoredValue() {
        clearTheme()
        let provider = ThemeProvider()
        #expect(provider.selected == .canarinho)
        #expect(provider.colors == ThemePalette.canarinho)
        clearTheme()
    }

    @Test func restoresStoredSelection() {
        clearTheme()
        UserDefaults.standard.set("selecaoAzul", forKey: storageKey)
        let provider = ThemeProvider()
        #expect(provider.selected == .selecaoAzul)
        #expect(provider.colors == ThemePalette.selecaoAzul)
        clearTheme()
    }

    @Test func selectPersistsToUserDefaults() {
        clearTheme()
        let provider = ThemeProvider()
        provider.selected = .jogaBonito
        #expect(UserDefaults.standard.string(forKey: storageKey) == "jogaBonito")
        clearTheme()
    }

    @Test func colorSchemeIsLightForCanarinhoOnly() {
        clearTheme()
        let provider = ThemeProvider()
        provider.selected = .canarinho
        #expect(provider.colorScheme == .light)
        provider.selected = .selecaoAzul
        #expect(provider.colorScheme == .dark)
        provider.selected = .jogaBonito
        #expect(provider.colorScheme == .dark)
        provider.selected = .darkFlix
        #expect(provider.colorScheme == .dark)
        clearTheme()
    }

    @Test func unknownStoredValueFallsToCanarinho() {
        clearTheme()
        UserDefaults.standard.set("campoVerde", forKey: storageKey)
        let provider = ThemeProvider()
        #expect(provider.selected == .canarinho)
        clearTheme()
    }

    @Test func allPalettesAreDistinct() {
        #expect(ThemePalette.canarinho != ThemePalette.selecaoAzul)
        #expect(ThemePalette.selecaoAzul != ThemePalette.jogaBonito)
        #expect(ThemePalette.jogaBonito != ThemePalette.darkFlix)
        #expect(ThemePalette.canarinho != ThemePalette.darkFlix)
    }

    @Test func darkFlixRestoresFromStorage() {
        clearTheme()
        UserDefaults.standard.set("darkFlix", forKey: storageKey)
        let provider = ThemeProvider()
        #expect(provider.selected == .darkFlix)
        #expect(provider.colors.accent == ThemePalette.darkFlix.accent)
        clearTheme()
    }

    @Test func silhouetteColorExistsOnAllPalettes() {
        #expect(ThemePalette.canarinho.silhouetteColor == Color(red: 0.0, green: 0.10, blue: 0.30))
        #expect(ThemePalette.selecaoAzul.silhouetteColor == Color.white)
        #expect(ThemePalette.jogaBonito.silhouetteColor == Color(red: 1.0, green: 0.82, blue: 0.0))
        #expect(ThemePalette.darkFlix.silhouetteColor == Color(red: 0.89, green: 0.12, blue: 0.15))
    }
}
