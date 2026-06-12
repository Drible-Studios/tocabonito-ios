import AVFoundation
import SwiftData
import SwiftUI

@main
struct DebridflixApp: App {
    private let modelContainer: ModelContainer
    private let dependencyContainer: DependencyContainer
    @State private var coordinator = AppCoordinator()

    init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("⚠️ AVAudioSession setup failed: \(error)")
        }

        let schema = Schema([FavoriteItem.self, WatchProgressRecord.self])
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
        if !tmdbKey.isEmpty && !rdKey.isEmpty {
            self.dependencyContainer = DependencyContainer.live(
                tmdbApiKey: tmdbKey,
                realDebridApiKey: rdKey,
                modelContainer: container
            )
        } else {
            self.dependencyContainer = DependencyContainer.mock(modelContainer: container)
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(coordinator: coordinator, container: dependencyContainer)
                .preferredColorScheme(.dark)
        }
        .modelContainer(modelContainer)
    }
}
