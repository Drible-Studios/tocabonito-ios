import SwiftUI

struct ContentCarouselView: View {
    let title: String
    let items: [MediaItem]
    var progressMap: [String: Double] = [:]
    var onSelectItem: ((MediaItem) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Text(title)
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                .padding(.horizontal, DebridflixTheme.Spacing.lg)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: DebridflixTheme.Spacing.sm) {
                    ForEach(items) { item in
                        Button {
                            onSelectItem?(item)
                        } label: {
                            PosterCardView(
                                title: item.title,
                                posterURL: item.posterURL,
                                progress: progressMap[item.id]
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, DebridflixTheme.Spacing.lg)
            }
        }
    }
}
