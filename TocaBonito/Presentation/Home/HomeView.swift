import SwiftUI

struct HomeView: View {
    @Environment(ThemeProvider.self) private var theme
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
        .background(
            ZStack {
                theme.colors.background
                GeometricPattern(accent: theme.colors.accent, secondary: theme.colors.secondary)
                    .opacity(0.05)
            }
            .ignoresSafeArea()
        )
        .task {
            await viewModel.loadContent()
        }
    }

    private var contentView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: TocaBonitoTheme.Spacing.xl) {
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
        VStack(spacing: TocaBonitoTheme.Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(theme.colors.accent)
            Text(message)
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                Task { await viewModel.loadContent() }
            }
            .foregroundStyle(theme.colors.accent)
        }
        .padding(TocaBonitoTheme.Spacing.xxl)
    }
}

private struct GeometricPattern: View {
    let accent: Color
    let secondary: Color

    var body: some View {
        Canvas { context, size in
            let cellSize: CGFloat = 30
            for row in stride(from: 0, to: size.height, by: cellSize) {
                for col in stride(from: 0, to: size.width, by: cellSize) {
                    let isEven = (Int(row / cellSize) + Int(col / cellSize)) % 2 == 0
                    var path = Path()
                    path.move(to: CGPoint(x: col, y: row))
                    path.addLine(to: CGPoint(x: col + cellSize, y: row))
                    path.addLine(to: CGPoint(x: col + cellSize / 2, y: row + cellSize))
                    path.closeSubpath()
                    context.fill(path, with: .color(isEven ? accent : secondary))
                }
            }
        }
    }
}
