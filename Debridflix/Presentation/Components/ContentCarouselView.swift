import SwiftUI

struct ContentCarouselView: View {
    let title: String
    let items: [MediaItem]
    var progressMap: [String: Double] = [:]
    var onSelectItem: ((MediaItem) -> Void)?

    @State private var lastVisibleItemId: String?

    var body: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Text(title)
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                .padding(.horizontal, DebridflixTheme.Spacing.lg)

            ScrollViewReader { proxy in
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
                            .id(item.id)
                            .onAppear { lastVisibleItemId = item.id }
                        }
                    }
                    .padding(.horizontal, DebridflixTheme.Spacing.lg)
                }
                .onAppear {
                    if let itemId = lastVisibleItemId {
                        proxy.scrollTo(itemId, anchor: .leading)
                    }
                }
            }
        }
    }
}
