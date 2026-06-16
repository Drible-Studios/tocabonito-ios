import SwiftUI

struct HomeView: View {
    @State private var viewModel: HomeViewModel
    @State private var lastVisibleSection: String?
    var onSelectItem: ((MediaItem) -> Void)?

    init(viewModel: HomeViewModel, onSelectItem: ((MediaItem) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onSelectItem = onSelectItem
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if let error = viewModel.errorMessage {
                errorView(error)
            } else {
                contentView
            }
        }
        .background(DebridflixTheme.Colors.background)
        .task {
            await viewModel.loadContent()
        }
    }

    private var contentView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: DebridflixTheme.Spacing.xl) {
                    if let heroItem = viewModel.heroItem {
                        HeroBannerView(
                            item: heroItem,
                            onPlay: { onSelectItem?(heroItem) },
                            onMoreInfo: { onSelectItem?(heroItem) }
                        )
                        .id("hero")
                        .onAppear { lastVisibleSection = "hero" }
                    }

                    if !viewModel.continueWatchingItems.isEmpty {
                        ContentCarouselView(
                            title: "Continue Watching",
                            items: viewModel.continueWatchingItems,
                            progressMap: viewModel.continueWatchingProgressMap,
                            onSelectItem: { onSelectItem?($0) }
                        )
                        .id("continueWatching")
                        .onAppear { lastVisibleSection = "continueWatching" }
                    }

                    ContentCarouselView(
                        title: "Trending",
                        items: viewModel.trending,
                        onSelectItem: { onSelectItem?($0) }
                    )
                    .id("trending")
                    .onAppear { lastVisibleSection = "trending" }

                    ContentCarouselView(
                        title: "Popular Movies",
                        items: viewModel.popularMovies,
                        onSelectItem: { onSelectItem?($0) }
                    )
                    .id("popularMovies")
                    .onAppear { lastVisibleSection = "popularMovies" }

                    ContentCarouselView(
                        title: "Popular Series",
                        items: viewModel.popularSeries,
                        onSelectItem: { onSelectItem?($0) }
                    )
                    .id("popularSeries")
                    .onAppear { lastVisibleSection = "popularSeries" }
                }
            }
            .onAppear {
                if let section = lastVisibleSection, section != "hero" {
                    proxy.scrollTo(section, anchor: .top)
                }
            }
        }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: DebridflixTheme.Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(DebridflixTheme.Colors.accent)
            Text(message)
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                Task { await viewModel.loadContent() }
            }
            .foregroundStyle(DebridflixTheme.Colors.accent)
        }
        .padding(DebridflixTheme.Spacing.xxl)
    }
}
