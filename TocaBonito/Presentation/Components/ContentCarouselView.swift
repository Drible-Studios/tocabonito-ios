import SwiftUI

struct ContentCarouselView: View {
    @Environment(ThemeProvider.self) private var theme
    let title: String
    let items: [MediaItem]
    var progressMap: [String: Double] = [:]
    var onSelectItem: ((MediaItem) -> Void)?

    @State private var lastVisibleItemId: String?

    var body: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            Text(title)
                .font(TocaBonitoTheme.Fonts.sectionTitle)
                .foregroundStyle(theme.colors.textPrimary)
                .padding(.horizontal, TocaBonitoTheme.Spacing.lg)

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: TocaBonitoTheme.Spacing.sm) {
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
                    .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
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

