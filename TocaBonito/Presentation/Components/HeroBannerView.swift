import SwiftUI

struct HeroBannerView: View {
    let item: MediaItem
    var onPlay: (() -> Void)?
    var onMoreInfo: (() -> Void)?

    var body: some View {
        GeometryReader { geo in
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: item.backdropURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure, .empty:
                    Rectangle()
                        .fill(TocaBonitoTheme.Colors.cardBackground)
                @unknown default:
                    Rectangle()
                        .fill(TocaBonitoTheme.Colors.cardBackground)
                }
            }
            .frame(width: geo.size.width, height: TocaBonitoTheme.Hero.height)
            .clipped()

            LinearGradient(
                colors: [.clear, TocaBonitoTheme.Colors.gradientBottom],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.md) {
                Text(item.title)
                    .font(TocaBonitoTheme.Fonts.heroTitle)
                    .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)

                Text(item.overview)
                    .font(TocaBonitoTheme.Fonts.body)
                    .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
                    .lineLimit(2)

                HStack(spacing: TocaBonitoTheme.Spacing.md) {
                    Button(action: { onPlay?() }) {
                        HStack(spacing: TocaBonitoTheme.Spacing.xs) {
                            Image(systemName: "play.fill")
                            Text("Play")
                        }
                        .font(TocaBonitoTheme.Fonts.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.black)
                        .padding(.horizontal, TocaBonitoTheme.Spacing.xl)
                        .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
                    }
                    .accessibilityIdentifier(AccessibilityID.Home.heroPlayButton)

                    Button(action: { onMoreInfo?() }) {
                        HStack(spacing: TocaBonitoTheme.Spacing.xs) {
                            Image(systemName: "info.circle")
                            Text("More Info")
                        }
                        .font(TocaBonitoTheme.Fonts.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)
                        .padding(.horizontal, TocaBonitoTheme.Spacing.xl)
                        .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                        .background(TocaBonitoTheme.Colors.surfaceElevated.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
                    }
                    .accessibilityIdentifier(AccessibilityID.Home.heroMoreInfoButton)
                }
            }
            .padding(TocaBonitoTheme.Spacing.lg)
        }
        }
        .frame(height: TocaBonitoTheme.Hero.height)
    }
}
