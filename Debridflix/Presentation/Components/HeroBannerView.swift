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
                        .fill(DebridflixTheme.Colors.cardBackground)
                @unknown default:
                    Rectangle()
                        .fill(DebridflixTheme.Colors.cardBackground)
                }
            }
            .frame(width: geo.size.width, height: DebridflixTheme.Hero.height)
            .clipped()

            LinearGradient(
                colors: [.clear, DebridflixTheme.Colors.gradientBottom],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.md) {
                Text(item.title)
                    .font(DebridflixTheme.Fonts.heroTitle)
                    .foregroundStyle(DebridflixTheme.Colors.textPrimary)

                Text(item.overview)
                    .font(DebridflixTheme.Fonts.body)
                    .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                    .lineLimit(2)

                HStack(spacing: DebridflixTheme.Spacing.md) {
                    Button(action: { onPlay?() }) {
                        HStack(spacing: DebridflixTheme.Spacing.xs) {
                            Image(systemName: "play.fill")
                            Text("Play")
                        }
                        .font(DebridflixTheme.Fonts.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.black)
                        .padding(.horizontal, DebridflixTheme.Spacing.xl)
                        .padding(.vertical, DebridflixTheme.Spacing.sm)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small))
                    }
                    .accessibilityIdentifier(AccessibilityID.Home.heroPlayButton)

                    Button(action: { onMoreInfo?() }) {
                        HStack(spacing: DebridflixTheme.Spacing.xs) {
                            Image(systemName: "info.circle")
                            Text("More Info")
                        }
                        .font(DebridflixTheme.Fonts.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                        .padding(.horizontal, DebridflixTheme.Spacing.xl)
                        .padding(.vertical, DebridflixTheme.Spacing.sm)
                        .background(DebridflixTheme.Colors.surfaceElevated.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small))
                    }
                    .accessibilityIdentifier(AccessibilityID.Home.heroMoreInfoButton)
                }
            }
            .padding(DebridflixTheme.Spacing.lg)
        }
        }
        .frame(height: DebridflixTheme.Hero.height)
    }
}
