import AVFoundation
import Foundation
import SwiftData
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "DI")

@MainActor
protocol DependencyContaining {
    var catalogRepository: any CatalogRepository { get }
    var streamRepository: any StreamRepository { get }
    var favoritesRepository: any FavoritesRepository { get }
    var progressRepository: any ProgressRepository { get }
    var settingsSyncService: any SettingsSyncService { get }
    var favoritesSyncService: any FavoritesSyncService { get }
    var progressSyncService: any ProgressSyncService { get }
    var dataPortabilityService: any DataPortabilityService { get }
    var syncStatusProvider: any SyncStatusProvider { get }
    var cloudAccountProvider: any CloudAccountProvider { get }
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
    let settingsSyncService: any SettingsSyncService
    let favoritesSyncService: any FavoritesSyncService
    let progressSyncService: any ProgressSyncService
    let dataPortabilityService: any DataPortabilityService
    let syncStatusProvider: any SyncStatusProvider
    let cloudAccountProvider: any CloudAccountProvider

    init(
        catalogRepository: any CatalogRepository,
        streamRepository: any StreamRepository,
        favoritesRepository: any FavoritesRepository,
        progressRepository: any ProgressRepository,
        openSubtitlesClient: OpenSubtitlesClient,
        downloadRepository: any DownloadRepository,
        fileStorageRepository: any FileStorageRepository,
        downloadManager: DownloadManager,
        settingsSyncService: any SettingsSyncService,
        favoritesSyncService: any FavoritesSyncService,
        progressSyncService: any ProgressSyncService,
        dataPortabilityService: any DataPortabilityService,
        syncStatusProvider: any SyncStatusProvider,
        cloudAccountProvider: any CloudAccountProvider
    ) {
        self.catalogRepository = catalogRepository
        self.streamRepository = streamRepository
        self.favoritesRepository = favoritesRepository
        self.progressRepository = progressRepository
        self.openSubtitlesClient = openSubtitlesClient
        self.downloadRepository = downloadRepository
        self.fileStorageRepository = fileStorageRepository
        self.downloadManager = downloadManager
        self.settingsSyncService = settingsSyncService
        self.favoritesSyncService = favoritesSyncService
        self.progressSyncService = progressSyncService
        self.dataPortabilityService = dataPortabilityService
        self.syncStatusProvider = syncStatusProvider
        self.cloudAccountProvider = cloudAccountProvider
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

        let firestoreDocProvider = LiveFirestoreDocumentProvider()
        let firestoreKVStore = FirestoreKeyValueSyncStore(documentProvider: firestoreDocProvider)
        let syncService = FirebaseSettingsSyncService(
            localStore: UserDefaults.standard,
            remoteStore: firestoreKVStore,
            syncKeys: [
                SettingsViewModel.preferredAudioLanguageKey,
                SettingsViewModel.preferredSubtitleLanguageKey,
                SettingsViewModel.autoPlayNextEpisodeKey,
                SettingsViewModel.downloadPreferredQualityKey,
                SettingsViewModel.allowCellularDownloadsKey,
                SettingsViewModel.preferredCodecKey,
                SettingsViewModel.preferredSourceKey,
                SettingsViewModel.boostPortugueseAudioKey,
            ]
        )
        let cloudAccountProvider = FirebaseAccountProvider(authClient: LiveFirebaseAuthClient())
        let syncEnabled = UserDefaults.standard.bool(forKey: SettingsViewModel.cloudSyncEnabledKey)
        let syncStatusProvider = FirebaseSyncStatusProvider(
            stateSource: LiveFirebaseSyncStateSource(),
            syncEnabled: syncEnabled
        )
        let dataPortabilityService = LiveDataPortabilityService(
            favoritesRepo: favoritesRepo,
            progressRepo: progressRepo,
            settingsStore: UserDefaults.standard
        )
        let favoritesSyncService = FirebaseFavoritesSyncService(
            firestoreClient: LiveFirestoreFavoritesClient(),
            favoritesRepo: favoritesRepo
        )
        let progressSyncService = FirebaseProgressSyncService(
            firestoreClient: LiveFirestoreProgressClient(),
            progressRepo: progressRepo
        )

        return DependencyContainer(
            catalogRepository: catalogRepo,
            streamRepository: streamRepo,
            favoritesRepository: favoritesRepo,
            progressRepository: progressRepo,
            openSubtitlesClient: osClient,
            downloadRepository: downloadRepository,
            fileStorageRepository: fileStorageRepository,
            downloadManager: downloadManager,
            settingsSyncService: syncService,
            favoritesSyncService: favoritesSyncService,
            progressSyncService: progressSyncService,
            dataPortabilityService: dataPortabilityService,
            syncStatusProvider: syncStatusProvider,
            cloudAccountProvider: cloudAccountProvider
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
            downloadManager: downloadManager,
            settingsSyncService: MockSettingsSyncService(),
            favoritesSyncService: MockFavoritesSyncService(),
            progressSyncService: MockProgressSyncService(),
            dataPortabilityService: LiveDataPortabilityService(
                favoritesRepo: favoritesRepo,
                progressRepo: progressRepo,
                settingsStore: UserDefaults.standard
            ),
            syncStatusProvider: MockSyncStatusProvider(),
            cloudAccountProvider: MockCloudAccountProvider()
        )
    }
}
