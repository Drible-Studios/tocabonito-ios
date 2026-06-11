import SwiftUI

struct LoadingView: View {
    @State private var isAnimating = false

    var body: some View {
        VStack(spacing: DebridflixTheme.Spacing.xl) {
            shimmerRow
            shimmerRow
            shimmerRow
        }
        .padding(DebridflixTheme.Spacing.lg)
        .onAppear {
            isAnimating = true
        }
    }

    private var shimmerRow: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small)
                .fill(DebridflixTheme.Colors.cardBackground)
                .frame(width: 120, height: 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DebridflixTheme.Spacing.sm) {
                    ForEach(0..<5, id: \.self) { _ in
                        shimmerCard
                    }
                }
            }
        }
    }

    private var shimmerCard: some View {
        RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium)
            .fill(DebridflixTheme.Colors.cardBackground)
            .frame(width: DebridflixTheme.Poster.width, height: DebridflixTheme.Poster.height)
            .opacity(isAnimating ? 0.4 : 0.8)
            .animation(
                .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                value: isAnimating
            )
    }
}
