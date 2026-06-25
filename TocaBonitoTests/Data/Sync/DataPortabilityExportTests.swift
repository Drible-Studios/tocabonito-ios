// TocaBonitoTests/Data/Sync/DataPortabilityExportTests.swift
import Testing
import Foundation
import SwiftData
@testable import TocaBonito

@Suite("DataPortabilityService Export")
struct DataPortabilityExportTests {

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([FavoriteItem.self, WatchProgressRecord.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @Test func exportEmptyReposReturnsEmptyBackup() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()

        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = try await service.exportAll()
        #expect(backup.version == 1)
        #expect(backup.sourceProvider == "local")
        #expect(backup.favorites.isEmpty)
        #expect(backup.watchProgress.isEmpty)
        #expect(backup.settings.isEmpty)
    }

    @Test func exportIncludesFavorites() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()

        let item = MediaItem(
            id: "tt1234",
            title: "Inception",
            overview: "Dreams",
            posterPath: "/p.jpg",
            backdropPath: nil,
            mediaType: .movie,
            releaseYear: 2010,
            voteAverage: 8.8,
            genreIds: [28]
        )
        await favRepo.add(item)

        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = try await service.exportAll()
        #expect(backup.favorites.count == 1)
        #expect(backup.favorites[0].mediaId == "tt1234")
        #expect(backup.favorites[0].title == "Inception")
        #expect(backup.favorites[0].genreIds == [28])
    }

    @Test func exportIncludesWatchProgress() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()

        let media = MediaItem(
            id: "tt5678",
            title: "Breaking Bad",
            overview: "Chemistry",
            posterPath: nil,
            backdropPath: nil,
            mediaType: .series,
            releaseYear: 2008,
            voteAverage: 9.5,
            genreIds: [18]
        )
        // currentTime=1800, duration=3600 → 50% → passes shouldShowInContinueWatching filter
        let progress = WatchProgress(
            id: "tt5678_s1e1",
            mediaItem: media,
            currentTime: 1800,
            duration: 3600,
            lastWatched: .now,
            episodeId: "s1e1"
        )
        await progressRepo.save(progress: progress)

        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = try await service.exportAll()
        #expect(backup.watchProgress.count == 1)
        #expect(backup.watchProgress[0].mediaId == "tt5678")
        #expect(backup.watchProgress[0].episodeId == "s1e1")
        #expect(backup.watchProgress[0].currentTime == 1800)
    }

    @Test func exportIncludesSettings() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()
        settingsStore.set("H265", forKey: "tocabonito_preferred_codec")
        settingsStore.set("true", forKey: "tocabonito_boost_pt_audio")

        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = try await service.exportAll()
        #expect(backup.settings["tocabonito_preferred_codec"] == "H265")
        #expect(backup.settings["tocabonito_boost_pt_audio"] == "true")
    }
}
