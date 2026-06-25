import SwiftUI

struct LoadingView: View {
    @Environment(ThemeProvider.self) private var theme
    @State private var isAnimating = false

    var body: some View {
        VStack(spacing: TocaBonitoTheme.Spacing.xl) {
            shimmerRow
            shimmerRow
            shimmerRow
        }
        .padding(TocaBonitoTheme.Spacing.lg)
        .onAppear {
            isAnimating = true
        }
    }

    private var shimmerRow: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small)
                .fill(theme.colors.cardBackground)
                .frame(width: 120, height: 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: TocaBonitoTheme.Spacing.sm) {
                    ForEach(0..<5, id: \.self) { _ in
                        shimmerCard
                    }
                }
            }
        }
    }

    private var shimmerCard: some View {
        RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium)
            .fill(theme.colors.cardBackground)
            .frame(width: TocaBonitoTheme.Poster.width, height: TocaBonitoTheme.Poster.height)
            .opacity(isAnimating ? 0.4 : 0.8)
            .animation(
                .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                value: isAnimating
            )
    }
}
