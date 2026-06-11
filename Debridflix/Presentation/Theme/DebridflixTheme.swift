import SwiftUI

enum DebridflixTheme {
    enum Colors {
        static let background = Color.black
        static let cardBackground = Color(red: 0.1, green: 0.1, blue: 0.1)
        static let surfaceElevated = Color(red: 0.15, green: 0.15, blue: 0.15)
        static let accent = Color(red: 229 / 255, green: 9 / 255, blue: 20 / 255) // #E50914
        static let textPrimary = Color.white
        static let textSecondary = Color(white: 0.7)
        static let textTertiary = Color(white: 0.5)
        static let gradientBottom = Color.black.opacity(0.8)
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum CornerRadius {
        static let small: CGFloat = 4
        static let medium: CGFloat = 8
        static let large: CGFloat = 12
    }

    enum Poster {
        static let width: CGFloat = 120
        static let height: CGFloat = 180
        static let aspectRatio: CGFloat = 2.0 / 3.0
    }

    enum Hero {
        static let height: CGFloat = 450
    }

    enum Fonts {
        static let heroTitle = Font.system(size: 28, weight: .bold)
        static let sectionTitle = Font.system(size: 18, weight: .semibold)
        static let cardTitle = Font.system(size: 12, weight: .medium)
        static let body = Font.system(size: 14, weight: .regular)
        static let caption = Font.system(size: 11, weight: .regular)
    }
}
