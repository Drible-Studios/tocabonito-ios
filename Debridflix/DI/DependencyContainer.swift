import AVFoundation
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
    let downloadRepository: any DownloadRepository
    let fileStorageRepository: any FileStorageRepository
    let downloadManager: DownloadManager

    init(
        catalogRepository: any CatalogRepository,
        streamRepository: any StreamRepository,
        favoritesRepository: any FavoritesRepository,
        progressRepository: any ProgressRepository,
        openSubtitlesClient: OpenSubtitlesClient,
        downloadRepository: any DownloadRepository,
        fileStorageRepository: any FileStorageRepository,
        downloadManager: DownloadManager
    ) {
        self.catalogRepository = catalogRepository
        self.streamRepository = streamRepository
        self.favoritesRepository = favoritesRepository
        self.progressRepository = progressRepository
        self.openSubtitlesClient = openSubtitlesClient
        self.downloadRepository = downloadRepository
        self.fileStorageRepository = fileStorageRepository
        self.downloadManager = downloadManager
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

        let downloadRepository = SwiftDataDownloadRepository(modelContainer: modelContainer)
        let fileStorageRepository = LocalFileStorageRepository()
        let networkObserver = NetworkObserver()
        let rateLimiter = RDRateLimiter(maxTokens: 10, refillInterval: 60)
        let downloadManager = DownloadManager(
            downloadRepo: downloadRepository,
            fileStorage: fileStorageRepository,
            verifier: AVAssetIntegrityVerifier(),
            networkObserver: networkObserver,
            rateLimiter: rateLimiter
        )

        return DependencyContainer(
            catalogRepository: catalogRepo,
            streamRepository: streamRepo,
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo,
            openSubtitlesClient: osClient,
            downloadRepository: downloadRepository,
            fileStorageRepository: fileStorageRepository,
            downloadManager: downloadManager
        )
    }

    static func mock(modelContainer: ModelContainer) -> DependencyContainer {
        let favoritesRepo = SwiftDataFavoritesRepository(modelContainer: modelContainer)
        let progressRepo = SwiftDataProgressRepository(modelContainer: modelContainer)

        let downloadRepository = MockDownloadRepository()
        let fileStorageRepository = MockFileStorageRepository()
        let downloadManager = DownloadManager(
            downloadRepo: downloadRepository,
            fileStorage: fileStorageRepository,
            verifier: AVAssetIntegrityVerifier(),
            networkObserver: NetworkObserver(),
            rateLimiter: RDRateLimiter(maxTokens: 100, refillInterval: 1)
        )

        return DependencyContainer(
            catalogRepository: MockCatalogRepository(),
            streamRepository: MockStreamRepository(),
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo,
            openSubtitlesClient: OpenSubtitlesClient(apiKey: "", httpClient: HTTPClient()),
            downloadRepository: downloadRepository,
            fileStorageRepository: fileStorageRepository,
            downloadManager: downloadManager
        )
    }
}
