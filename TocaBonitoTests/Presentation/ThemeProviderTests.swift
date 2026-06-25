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
        provider.selected = .campoVerde
        #expect(UserDefaults.standard.string(forKey: storageKey) == "campoVerde")
        clearTheme()
    }

    @Test func colorSchemeIsLightForCanarinhoOnly() {
        clearTheme()
        let provider = ThemeProvider()
        provider.selected = .canarinho
        #expect(provider.colorScheme == .light)
        provider.selected = .selecaoAzul
        #expect(provider.colorScheme == .dark)
        provider.selected = .campoVerde
        #expect(provider.colorScheme == .dark)
        clearTheme()
    }

    @Test func unknownStoredValueFallsToCanarinho() {
        clearTheme()
        UserDefaults.standard.set("invalidTheme", forKey: storageKey)
        let provider = ThemeProvider()
        #expect(provider.selected == .canarinho)
        clearTheme()
    }

    @Test func allPalettesAreDistinct() {
        #expect(ThemePalette.canarinho != ThemePalette.selecaoAzul)
        #expect(ThemePalette.selecaoAzul != ThemePalette.campoVerde)
        #expect(ThemePalette.canarinho != ThemePalette.campoVerde)
    }
}
