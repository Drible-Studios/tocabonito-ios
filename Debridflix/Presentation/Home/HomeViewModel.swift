import SwiftUI

@Observable @MainActor
final class HomeViewModel {
    private let catalogRepository: any CatalogRepository
    private let progressRepository: any ProgressRepository

    var trending: [MediaItem] = []
    var popularMovies: [MediaItem] = []
    var popularSeries: [MediaItem] = []
    var continueWatching: [WatchProgress] = []
    var heroItem: MediaItem?
    var isLoading = true
    var errorMessage: String?

    init(catalogRepository: any CatalogRepository, progressRepository: any ProgressRepository) {
        self.catalogRepository = catalogRepository
        self.progressRepository = progressRepository
    }

    func loadContent() async {
        isLoading = true
        errorMessage = nil

        async let trendingTask = catalogRepository.trending()
        async let moviesTask = catalogRepository.popular(type: .movie)
        async let seriesTask = catalogRepository.popular(type: .series)
        async let progressTask = progressRepository.continueWatching()

        do {
            let (trendingResult, moviesResult, seriesResult, progressResult) = try await (
                trendingTask, moviesTask, seriesTask, progressTask
            )
            trending = trendingResult
            popularMovies = moviesResult
            popularSeries = seriesResult
            continueWatching = progressResult.filter { $0.shouldShowInContinueWatching }
            heroItem = trending.first
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    var continueWatchingProgressMap: [String: Double] {
        var map: [String: Double] = [:]
        for progress in continueWatching {
            map[progress.mediaItem.id] = progress.percentComplete
        }
        return map
    }

    var continueWatchingItems: [MediaItem] {
        continueWatching.map { $0.mediaItem }
    }
}
