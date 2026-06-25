import SwiftUI

struct PosterCardView: View {
    @Environment(ThemeProvider.self) private var theme
    let title: String
    let posterURL: URL?
    var progress: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.xs) {
            ZStack(alignment: .bottom) {
                AsyncImage(url: posterURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(TocaBonitoTheme.Poster.aspectRatio, contentMode: .fill)
                    case .failure:
                        posterPlaceholder
                    case .empty:
                        posterPlaceholder
                            .overlay {
                                ProgressView()
                                    .tint(theme.colors.textSecondary)
                            }
                    @unknown default:
                        posterPlaceholder
                    }
                }
                .frame(width: TocaBonitoTheme.Poster.width, height: TocaBonitoTheme.Poster.height)
                .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium))

                if let progress, progress > 0 {
                    GeometryReader { geometry in
                        VStack {
                            Spacer()
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.5))
                                    .frame(height: 3)
                                Rectangle()
                                    .fill(theme.colors.accent)
                                    .frame(width: geometry.size.width * progress, height: 3)
                            }
                        }
                    }
                    .frame(width: TocaBonitoTheme.Poster.width, height: TocaBonitoTheme.Poster.height)
                    .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium))
                }

                Triangle()
                    .fill(theme.colors.accent)
                    .frame(width: 10, height: 10)
                    .rotationEffect(.degrees(90))
                    .position(x: TocaBonitoTheme.Poster.width - 5, y: 5)
            }

            Text(title)
                .font(TocaBonitoTheme.Fonts.cardTitle)
                .foregroundStyle(theme.colors.textSecondary)
                .lineLimit(2)
                .frame(width: TocaBonitoTheme.Poster.width, alignment: .leading)
        }
    }

    private struct Triangle: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: rect.width, y: rect.height / 2))
            path.addLine(to: CGPoint(x: 0, y: rect.height))
            path.closeSubpath()
            return path
        }
    }

    private var posterPlaceholder: some View {
        RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium)
            .fill(theme.colors.cardBackground)
            .frame(width: TocaBonitoTheme.Poster.width, height: TocaBonitoTheme.Poster.height)
            .overlay {
                Image(systemName: "film")
                    .font(.title)
                    .foregroundStyle(theme.colors.textTertiary)
            }
    }
}
