// TocaBonito/Presentation/Theme/ThemePalette.swift
import SwiftUI

struct ThemePalette: Equatable, Sendable {
    let background: Color
    let cardBackground: Color
    let surfaceElevated: Color
    let accent: Color
    let secondary: Color
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let gradientBottom: Color
    let silhouetteColor: Color
    let colorScheme: ColorScheme
}

extension ThemePalette {
    static let canarinho = ThemePalette(
        background: Color(red: 1.0, green: 0.82, blue: 0.0),
        cardBackground: Color(red: 0.0, green: 0.10, blue: 0.30),
        surfaceElevated: Color(red: 0.80, green: 0.65, blue: 0.0),
        accent: Color(red: 0.0, green: 0.61, blue: 0.23),
        secondary: Color(red: 0.0, green: 0.10, blue: 0.30),
        textPrimary: Color(red: 0.0, green: 0.10, blue: 0.30),
        textSecondary: Color(red: 0.0, green: 0.10, blue: 0.30).opacity(0.7),
        textTertiary: Color(red: 0.0, green: 0.10, blue: 0.30).opacity(0.5),
        gradientBottom: Color(red: 1.0, green: 0.82, blue: 0.0).opacity(0.85),
        silhouetteColor: Color(red: 0.0, green: 0.10, blue: 0.30),
        colorScheme: .light
    )

    static let selecaoAzul = ThemePalette(
        background: Color(red: 0.0, green: 0.10, blue: 0.30),
        cardBackground: Color(red: 0.0, green: 0.14, blue: 0.40),
        surfaceElevated: Color(red: 0.0, green: 0.20, blue: 0.60),
        accent: Color(red: 1.0, green: 0.82, blue: 0.0),
        secondary: Color(red: 0.0, green: 0.61, blue: 0.23),
        textPrimary: Color.white,
        textSecondary: Color.white.opacity(0.7),
        textTertiary: Color.white.opacity(0.5),
        gradientBottom: Color(red: 0.0, green: 0.10, blue: 0.30).opacity(0.85),
        silhouetteColor: Color.white,
        colorScheme: .dark
    )

    static let jogaBonito = ThemePalette(
        background: Color(red: 0.0, green: 0.18, blue: 0.10),
        cardBackground: Color(red: 0.0, green: 0.24, blue: 0.14),
        surfaceElevated: Color(red: 0.0, green: 0.30, blue: 0.18),
        accent: Color(red: 1.0, green: 0.82, blue: 0.0),
        secondary: Color(red: 0.0, green: 0.20, blue: 0.60),
        textPrimary: Color(red: 1.0, green: 0.82, blue: 0.0),
        textSecondary: Color.white.opacity(0.75),
        textTertiary: Color.white.opacity(0.5),
        gradientBottom: Color(red: 0.0, green: 0.18, blue: 0.10).opacity(0.85),
        silhouetteColor: Color(red: 1.0, green: 0.82, blue: 0.0),
        colorScheme: .dark
    )

    static let darkFlix = ThemePalette(
        background: Color(red: 0.08, green: 0.08, blue: 0.08),
        cardBackground: Color(red: 0.12, green: 0.12, blue: 0.12),
        surfaceElevated: Color(red: 0.18, green: 0.18, blue: 0.18),
        accent: Color(red: 0.89, green: 0.12, blue: 0.15),
        secondary: Color(red: 0.30, green: 0.30, blue: 0.30),
        textPrimary: Color.white,
        textSecondary: Color.white.opacity(0.7),
        textTertiary: Color.white.opacity(0.5),
        gradientBottom: Color(red: 0.08, green: 0.08, blue: 0.08).opacity(0.85),
        silhouetteColor: Color(red: 0.89, green: 0.12, blue: 0.15),
        colorScheme: .dark
    )
}
