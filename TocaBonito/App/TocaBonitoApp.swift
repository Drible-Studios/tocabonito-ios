import AVFoundation
import SwiftData
import SwiftUI

@main
struct TocaBonitoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    private let modelContainer: ModelContainer
    private let dependencyContainer: DependencyContainer
    @State private var coordinator = AppCoordinator()
    @State private var themeProvider = ThemeProvider()

    init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("⚠️ AVAudioSession setup failed: \(error)")
        }

        let schema = Schema([FavoriteItem.self, WatchProgressRecord.self, DownloadRecord.self])
        FirebaseConfiguration.configureIfNeeded()
        let cloudSyncEnabled = UserDefaults.standard.bool(forKey: SettingsViewModel.cloudSyncEnabledKey)
        let configuration = ModelConfiguration(isStoredInMemoryOnly: false)
        let container: ModelContainer
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        self.modelContainer = container

        let tmdbKey = UserDefaults.standard.string(forKey: SettingsViewModel.tmdbApiKeyKey) ?? ""
        let rdKey = UserDefaults.standard.string(forKey: SettingsViewModel.realDebridApiKeyKey) ?? ""
        let depContainer: DependencyContainer
        if !tmdbKey.isEmpty && !rdKey.isEmpty {
            depContainer = DependencyContainer.live(
                tmdbApiKey: tmdbKey,
                realDebridApiKey: rdKey,
                modelContainer: container
            )
        } else {
            depContainer = DependencyContainer.mock(modelContainer: container)
        }
        self.dependencyContainer = depContainer

        Task {
            await depContainer.downloadManager.setupSession(streamRepo: depContainer.streamRepository)
            await depContainer.downloadManager.reconnectBackgroundSession()
            await depContainer.downloadManager.handleStalledRecords()
        }

        Task {
            // Sign in anonymously first — all Firestore writes need a UID
            _ = try? await depContainer.cloudAccountProvider.accountStatus()

            await depContainer.settingsSyncService.startObserving()
            await depContainer.settingsSyncService.pullAll()
            await depContainer.settingsSyncService.pushAll()
            await depContainer.favoritesSyncService.startObserving()
            await depContainer.progressSyncService.startObserving()
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(coordinator: coordinator, container: dependencyContainer)
                .environment(themeProvider)
                .preferredColorScheme(themeProvider.colorScheme)
        }
        .modelContainer(modelContainer)
    }
}
