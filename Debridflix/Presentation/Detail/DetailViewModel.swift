import SwiftUI

@Observable @MainActor
final class DetailViewModel {
    private let catalogRepository: any CatalogRepository
    private let streamRepository: any StreamRepository
    private let favoritesRepository: any FavoritesRepository

    let mediaItem: MediaItem
    var detailedItem: MediaItem?
    var seasons: [[Episode]] = []
    var selectedSeason: Int = 0
    var isFavorite = false
    var streams: [StreamOption] = []
    var isLoadingStreams = false
    var isLoading = true
    var errorMessage: String?

    init(
        mediaItem: MediaItem,
        catalogRepository: any CatalogRepository,
        streamRepository: any StreamRepository,
        favoritesRepository: any FavoritesRepository
    ) {
        self.mediaItem = mediaItem
        self.catalogRepository = catalogRepository
        self.streamRepository = streamRepository
        self.favoritesRepository = favoritesRepository
    }

    func loadDetails() async {
        isLoading = true
        errorMessage = nil

        do {
            async let detailsTask = catalogRepository.details(id: mediaItem.id, type: mediaItem.mediaType)
            async let favoriteTask = favoritesRepository.isFavorite(id: mediaItem.id)

            let (details, favorite) = try await (detailsTask, favoriteTask)
            detailedItem = details
            isFavorite = favorite

            if mediaItem.mediaType == .series {
                seasons = try await catalogRepository.seasons(seriesId: mediaItem.id)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func toggleFavorite() async {
        if isFavorite {
            await favoritesRepository.remove(id: mediaItem.id)
        } else {
            await favoritesRepository.add(detailedItem ?? mediaItem)
        }
        isFavorite.toggle()
    }

    func loadStreams(season: Int? = nil, episode: Int? = nil) async {
        isLoadingStreams = true
        do {
            streams = try await streamRepository.availableStreams(
                imdbId: mediaItem.id,
                type: mediaItem.mediaType,
                season: season,
                episode: episode
            )
        } catch {
            streams = []
        }
        isLoadingStreams = false
    }

    var currentEpisodes: [Episode] {
        guard selectedSeason < seasons.count else { return [] }
        return seasons[selectedSeason]
    }

    var displayItem: MediaItem {
        detailedItem ?? mediaItem
    }
}
