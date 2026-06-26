import SwiftUI

struct HeroBannerView: View {
    @Environment(ThemeProvider.self) private var theme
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
                        .fill(theme.colors.cardBackground)
                @unknown default:
                    Rectangle()
                        .fill(theme.colors.cardBackground)
                }
            }
            .frame(width: geo.size.width, height: TocaBonitoTheme.Hero.height)
            .clipped()

            LinearGradient(
                colors: [.clear, theme.colors.gradientBottom],
                startPoint: .center,
                endPoint: .bottom
            )

            // Top-left cantoneira
            Path { path in
                path.move(to: CGPoint(x: 0, y: 30))
                path.addLine(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: 30, y: 0))
            }
            .stroke(theme.colors.accent, lineWidth: 3)
            .frame(width: 30, height: 30)
            .position(x: 15, y: 15)

            // Top-right cantoneira
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: 30, y: 0))
                path.addLine(to: CGPoint(x: 30, y: 30))
            }
            .stroke(theme.colors.secondary, lineWidth: 3)
            .frame(width: 30, height: 30)
            .position(x: geo.size.width - 15, y: 15)

            VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.md) {
                Text(item.title)
                    .font(TocaBonitoTheme.Fonts.heroTitle)
                    .foregroundStyle(theme.colors.textPrimary)

                Text(item.overview)
                    .font(TocaBonitoTheme.Fonts.body)
                    .foregroundStyle(theme.colors.textSecondary)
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
                        .background(theme.colors.accent)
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
                        .foregroundStyle(theme.colors.textPrimary)
                        .padding(.horizontal, TocaBonitoTheme.Spacing.xl)
                        .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                        .background(theme.colors.surfaceElevated.opacity(0.7))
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
