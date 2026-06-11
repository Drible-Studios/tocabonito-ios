import SwiftUI

struct PosterCardView: View {
    let title: String
    let posterURL: URL?
    var progress: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
            ZStack(alignment: .bottom) {
                AsyncImage(url: posterURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(DebridflixTheme.Poster.aspectRatio, contentMode: .fill)
                    case .failure:
                        posterPlaceholder
                    case .empty:
                        posterPlaceholder
                            .overlay {
                                ProgressView()
                                    .tint(DebridflixTheme.Colors.textSecondary)
                            }
                    @unknown default:
                        posterPlaceholder
                    }
                }
                .frame(width: DebridflixTheme.Poster.width, height: DebridflixTheme.Poster.height)
                .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium))

                if let progress, progress > 0 {
                    GeometryReader { geometry in
                        VStack {
                            Spacer()
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.5))
                                    .frame(height: 3)
                                Rectangle()
                                    .fill(DebridflixTheme.Colors.accent)
                                    .frame(width: geometry.size.width * progress, height: 3)
                            }
                        }
                    }
                    .frame(width: DebridflixTheme.Poster.width, height: DebridflixTheme.Poster.height)
                    .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium))
                }
            }

            Text(title)
                .font(DebridflixTheme.Fonts.cardTitle)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                .lineLimit(2)
                .frame(width: DebridflixTheme.Poster.width, alignment: .leading)
        }
    }

    private var posterPlaceholder: some View {
        RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium)
            .fill(DebridflixTheme.Colors.cardBackground)
            .frame(width: DebridflixTheme.Poster.width, height: DebridflixTheme.Poster.height)
            .overlay {
                Image(systemName: "film")
                    .font(.title)
                    .foregroundStyle(DebridflixTheme.Colors.textTertiary)
            }
    }
}
