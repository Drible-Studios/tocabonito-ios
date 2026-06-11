import Foundation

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
}
