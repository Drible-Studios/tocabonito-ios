import Foundation
import SwiftData
import os

private let logger = Logger(subsystem: "com.debridflix", category: "DI")

@MainActor
protocol DependencyContaining {
    var catalogRepository: any CatalogRepository { get }
    var streamRepository: any StreamRepository { get }
    var favoritesRepository: any FavoritesRepository { get }
    var progressRepository: any ProgressRepository { get }
}

@MainActor @Observable
final class DependencyContainer: DependencyContaining {
    let catalogRepository: any CatalogRepository
    let streamRepository: any StreamRepository
    let favoritesRepository: any FavoritesRepository
    let progressRepository: any ProgressRepository
    let openSubtitlesClient: OpenSubtitlesClient

    init(
        catalogRepository: any CatalogRepository,
        streamRepository: any StreamRepository,
        favoritesRepository: any FavoritesRepository,
        progressRepository: any ProgressRepository,
        openSubtitlesClient: OpenSubtitlesClient
    ) {
        self.catalogRepository = catalogRepository
        self.streamRepository = streamRepository
        self.favoritesRepository = favoritesRepository
        self.progressRepository = progressRepository
        self.openSubtitlesClient = openSubtitlesClient
    }

    static func live(
        tmdbApiKey: String,
        realDebridApiKey: String,
        modelContainer: ModelContainer
    ) -> DependencyContainer {
        logger.info("🏗️ DI: creating live container")
        logger.info("🏗️ DI: TMDB key=\(tmdbApiKey.prefix(8))... RD key=\(realDebridApiKey.prefix(8))...")
        let httpClient = HTTPClient()
        let tmdbClient = TMDBClient(apiKey: tmdbApiKey, httpClient: httpClient)
        let torrentioClient = TorrentioClient(realDebridApiKey: realDebridApiKey, httpClient: httpClient)
        let realDebridClient = RealDebridClient(apiKey: realDebridApiKey, httpClient: httpClient)

        let osApiKey = UserDefaults.standard.string(forKey: SettingsViewModel.openSubtitlesApiKeyKey) ?? ""
        let osClient = OpenSubtitlesClient(apiKey: osApiKey, httpClient: httpClient)

        let catalogRepo = TMDBCatalogRepository(client: tmdbClient)
        let streamRepo = DebridStreamRepository(torrentioClient: torrentioClient, realDebridClient: realDebridClient)
        let favoritesRepo = SwiftDataFavoritesRepository(modelContainer: modelContainer)
        let progressRepo = SwiftDataProgressRepository(modelContainer: modelContainer)

        return DependencyContainer(
            catalogRepository: catalogRepo,
            streamRepository: streamRepo,
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo,
            openSubtitlesClient: osClient
        )
    }

    static func mock(modelContainer: ModelContainer) -> DependencyContainer {
        let favoritesRepo = SwiftDataFavoritesRepository(modelContainer: modelContainer)
        let progressRepo = SwiftDataProgressRepository(modelContainer: modelContainer)

        return DependencyContainer(
            catalogRepository: MockCatalogRepository(),
            streamRepository: MockStreamRepository(),
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo,
            openSubtitlesClient: OpenSubtitlesClient(apiKey: "", httpClient: HTTPClient())
        )
    }
}
