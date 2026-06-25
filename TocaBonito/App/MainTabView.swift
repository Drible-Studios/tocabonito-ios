import SwiftUI

struct MainTabView: View {
    @Environment(ThemeProvider.self) private var theme
    @State var coordinator: AppCoordinator
    let container: DependencyContainer

    var body: some View {
        TabView(selection: $coordinator.selectedTab) {
            Tab("Home", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack(path: $coordinator.homePath) {
                    homeContent
                        .navigationDestination(for: AppRoute.self) { route in
                            destinationView(for: route)
                        }
                }
            }

            Tab("Explore", systemImage: "rectangle.grid.2x2", value: AppTab.explore) {
                NavigationStack(path: $coordinator.explorePath) {
                    ExploreView(
                        viewModel: ExploreViewModel(catalogRepository: container.catalogRepository),
                        onSelectItem: { coordinator.navigateToDetail($0) }
                    )
                    .navigationTitle("Explore")
                    .navigationBarTitleDisplayMode(.inline)
                    .navigationDestination(for: AppRoute.self) { route in
                        destinationView(for: route)
                    }
                }
            }

            Tab("Search", systemImage: "magnifyingglass", value: AppTab.search) {
                NavigationStack(path: $coordinator.searchPath) {
                    searchContent
                        .navigationDestination(for: AppRoute.self) { route in
                            destinationView(for: route)
                        }
                }
            }

            Tab("Downloads", systemImage: "arrow.down.circle", value: AppTab.downloads) {
                NavigationStack(path: $coordinator.downloadsPath) {
                    DownloadsView(viewModel: DownloadsViewModel(downloadManager: container.downloadManager))
                        .navigationDestination(for: AppRoute.self) { route in
                            destinationView(for: route)
                        }
                }
            }

            Tab("My List", systemImage: "heart.fill", value: AppTab.myList) {
                NavigationStack(path: $coordinator.myListPath) {
                    myListContent
                        .navigationDestination(for: AppRoute.self) { route in
                            destinationView(for: route)
                        }
                }
            }
        }
        .tint(theme.colors.accent)
        .fullScreenCover(item: playerBinding) { route in
            if case .player(let streamOption, let mediaItem, let episodeId) = route {
                PlayerView(
                    viewModel: PlayerViewModel(
                        streamOption: streamOption,
                        allStreams: coordinator.currentStreams,
                        mediaItem: mediaItem,
                        episodeId: episodeId,
                        preferredLanguage: coordinator.preferredLanguage,
                        preferredSubtitleLanguage: coordinator.preferredSubtitleLanguage,
                        resolvedImdbId: coordinator.resolvedImdbId,
                        openSubtitlesClient: container.openSubtitlesClient,
                        streamRepository: container.streamRepository,
                        progressRepository: container.progressRepository
                    ),
                    onDismiss: { coordinator.dismissPlayer() }
                )
            }
        }
    }

    // MARK: - Tab Contents

    private var homeContent: some View {
        HomeView(
            viewModel: HomeViewModel(
                catalogRepository: container.catalogRepository,
                progressRepository: container.progressRepository
            ),
            onSelectItem: { coordinator.navigateToDetail($0) }
        )
        .navigationTitle("TocaBonito")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.colors.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    coordinator.navigateToSettings()
                } label: {
                    Image(systemName: "person.circle")
                        .foregroundStyle(theme.colors.textPrimary)
                }
                .accessibilityIdentifier("home.settingsButton")
            }
        }
    }

    private var searchContent: some View {
        SearchView(
            viewModel: SearchViewModel(
                catalogRepository: container.catalogRepository
            ),
            onSelectItem: { coordinator.navigateToDetail($0) }
        )
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var myListContent: some View {
        MyListView(
            viewModel: MyListViewModel(
                favoritesRepository: container.favoritesRepository
            ),
            onSelectItem: { coordinator.navigateToDetail($0) }
        )
        .navigationTitle("My List")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Navigation Destinations

    @ViewBuilder
    private func destinationView(for route: AppRoute) -> some View {
        switch route {
        case .detail(let item):
            DetailView(
                viewModel: DetailViewModel(
                    mediaItem: item,
                    catalogRepository: container.catalogRepository,
                    streamRepository: container.streamRepository,
                    favoritesRepository: container.favoritesRepository,
                    downloadManager: container.downloadManager
                ),
                onPlay: { stream, allStreams, language, subtitleLanguage, imdbId in
                    coordinator.presentPlayer(streamOption: stream, mediaItem: item, allStreams: allStreams, preferredLanguage: language, preferredSubtitleLanguage: subtitleLanguage, resolvedImdbId: imdbId)
                }
            )
        case .player:
            EmptyView()
        case .settings:
            SettingsView(dataPortabilityService: container.dataPortabilityService)
        }
    }

    // MARK: - Helper

    private var playerBinding: Binding<AppRoute?> {
        Binding(
            get: { coordinator.playerRoute },
            set: { coordinator.playerRoute = $0 }
        )
    }
}
