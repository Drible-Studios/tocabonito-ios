import Foundation
import SwiftData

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

    init(
        catalogRepository: any CatalogRepository,
        streamRepository: any StreamRepository,
        favoritesRepository: any FavoritesRepository,
        progressRepository: any ProgressRepository
    ) {
        self.catalogRepository = catalogRepository
        self.streamRepository = streamRepository
        self.favoritesRepository = favoritesRepository
        self.progressRepository = progressRepository
    }

    static func live(
        tmdbApiKey: String,
        realDebridApiKey: String,
        modelContainer: ModelContainer
    ) -> DependencyContainer {
        let httpClient = HTTPClient()
        let tmdbClient = TMDBClient(apiKey: tmdbApiKey, httpClient: httpClient)
        let torrentioClient = TorrentioClient(realDebridApiKey: realDebridApiKey, httpClient: httpClient)
        let realDebridClient = RealDebridClient(apiKey: realDebridApiKey, httpClient: httpClient)

        let catalogRepo = TMDBCatalogRepository(client: tmdbClient)
        let streamRepo = DebridStreamRepository(torrentioClient: torrentioClient, realDebridClient: realDebridClient)
        let favoritesRepo = SwiftDataFavoritesRepository(modelContainer: modelContainer)
        let progressRepo = SwiftDataProgressRepository(modelContainer: modelContainer)

        return DependencyContainer(
            catalogRepository: catalogRepo,
            streamRepository: streamRepo,
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo
        )
    }

    static func mock(modelContainer: ModelContainer) -> DependencyContainer {
        let favoritesRepo = SwiftDataFavoritesRepository(modelContainer: modelContainer)
        let progressRepo = SwiftDataProgressRepository(modelContainer: modelContainer)

        return DependencyContainer(
            catalogRepository: MockCatalogRepository(),
            streamRepository: MockStreamRepository(),
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo
        )
    }
}
