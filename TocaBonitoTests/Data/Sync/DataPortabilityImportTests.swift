// TocaBonitoTests/Data/Sync/DataPortabilityImportTests.swift
import Testing
import Foundation
import SwiftData
@testable import TocaBonito

@Suite("DataPortabilityService Import")
struct DataPortabilityImportTests {

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([FavoriteItem.self, WatchProgressRecord.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @Test func importFavoritesIntoEmptyRepo() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()
        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = PortableBackup(
            version: 1,
            exportedAt: .now,
            sourceProvider: "cloudkit",
            favorites: [
                PortableFavorite(
                    mediaId: "tt1",
                    title: "Movie 1",
                    overview: "O1",
                    posterPath: nil,
                    backdropPath: nil,
                    mediaType: "movie",
                    releaseYear: 2020,
                    voteAverage: 7.0,
                    genreIds: [28],
                    dateAdded: .now
                ),
                PortableFavorite(
                    mediaId: "tt2",
                    title: "Movie 2",
                    overview: "O2",
                    posterPath: nil,
                    backdropPath: nil,
                    mediaType: "movie",
                    releaseYear: 2021,
                    voteAverage: 8.0,
                    genreIds: [18],
                    dateAdded: .now
                ),
            ],
            watchProgress: [],
            settings: [:]
        )

        let result = try await service.importAll(backup)
        #expect(result.favoritesImported == 2)
        #expect(result.skippedDuplicates == 0)

        let all = await favRepo.all()
        #expect(all.count == 2)
    }

    @Test func importSkipsDuplicateFavorites() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()

        let existing = MediaItem(
            id: "tt1",
            title: "Movie 1",
            overview: "O1",
            posterPath: nil,
            backdropPath: nil,
            mediaType: .movie,
            releaseYear: 2020,
            voteAverage: 7.0,
            genreIds: [28]
        )
        await favRepo.add(existing)

        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = PortableBackup(
            version: 1,
            exportedAt: .now,
            sourceProvider: "cloudkit",
            favorites: [
                PortableFavorite(
                    mediaId: "tt1",
                    title: "Movie 1",
                    overview: "O1",
                    posterPath: nil,
                    backdropPath: nil,
                    mediaType: "movie",
                    releaseYear: 2020,
                    voteAverage: 7.0,
                    genreIds: [28],
                    dateAdded: .now
                ),
            ],
            watchProgress: [],
            settings: [:]
        )

        let result = try await service.importAll(backup)
        #expect(result.favoritesImported == 0)
        #expect(result.skippedDuplicates == 1)
    }

    @Test func importWatchProgressUpdatesNewerOnly() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()

        let oldDate = Date(timeIntervalSince1970: 1000000)
        let newDate = Date(timeIntervalSince1970: 2000000)

        let media = MediaItem(
            id: "tt1",
            title: "M",
            overview: "",
            posterPath: nil,
            backdropPath: nil,
            mediaType: .movie,
            releaseYear: 2020,
            voteAverage: 7.0,
            genreIds: []
        )
        // currentTime=500, duration=3600 → ~14% → passes shouldShowInContinueWatching (>120s and <90%)
        let existingProgress = WatchProgress(
            id: "tt1_",
            mediaItem: media,
            currentTime: 500,
            duration: 3600,
            lastWatched: newDate,
            episodeId: nil
        )
        await progressRepo.save(progress: existingProgress)

        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = PortableBackup(
            version: 1,
            exportedAt: .now,
            sourceProvider: "cloudkit",
            favorites: [],
            watchProgress: [
                PortableWatchProgress(
                    mediaId: "tt1",
                    episodeId: nil,
                    currentTime: 100,
                    duration: 3600,
                    lastWatched: oldDate,
                    mediaTitle: "M",
                    mediaType: "movie"
                ),
            ],
            settings: [:]
        )

        let result = try await service.importAll(backup)
        #expect(result.progressRecordsImported == 0)
        #expect(result.skippedDuplicates == 1)

        let current = await progressRepo.get(mediaId: "tt1", episodeId: nil)
        #expect(current?.currentTime == 500)
    }

    @Test func importSettingsOnlyAllowedKeys() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settingsStore = InMemoryKeyValueStore()
        let service = LiveDataPortabilityService(
            favoritesRepo: favRepo,
            progressRepo: progressRepo,
            settingsStore: settingsStore
        )

        let backup = PortableBackup(
            version: 1,
            exportedAt: .now,
            sourceProvider: "cloudkit",
            favorites: [],
            watchProgress: [],
            settings: [
                "tocabonito_preferred_codec": "H265",
                "tocabonito_realdebrid_api_key": "SHOULD_NOT_IMPORT",
            ]
        )

        let result = try await service.importAll(backup)
        #expect(result.settingsImported == 1)
        #expect(settingsStore.string(forKey: "tocabonito_preferred_codec") == "H265")
        #expect(settingsStore.string(forKey: "tocabonito_realdebrid_api_key") == nil)
    }
}
