// DebridflixTests/Data/Sync/IntegrationTests.swift
import Testing
import Foundation
import SwiftData
@testable import Debridflix

@Suite("Cloud Sync Integration")
struct IntegrationTests {

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([FavoriteItem.self, WatchProgressRecord.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @Test func fullExportImportRoundtrip() async throws {
        let sourceContainer = try makeContainer()
        let sourceFavRepo = SwiftDataFavoritesRepository(modelContainer: sourceContainer)
        let sourceProgressRepo = SwiftDataProgressRepository(modelContainer: sourceContainer)
        let sourceSettings = InMemoryKeyValueStore()
        sourceSettings.set("H265", forKey: "debridflix_preferred_codec")

        let movie = MediaItem(id: "tt111", title: "Test Movie", overview: "O", posterPath: "/p.jpg", backdropPath: nil, mediaType: .movie, releaseYear: 2024, voteAverage: 8.0, genreIds: [28, 12])
        await sourceFavRepo.add(movie)

        let media = MediaItem(id: "tt222", title: "Test Series", overview: "S", posterPath: nil, backdropPath: nil, mediaType: .series, releaseYear: 2023, voteAverage: 9.0, genreIds: [18])
        let progress = WatchProgress(id: "tt222_s1e1", mediaItem: media, currentTime: 1200, duration: 2400, lastWatched: .now, episodeId: "s1e1")
        await sourceProgressRepo.save(progress: progress)

        let sourceService = LiveDataPortabilityService(favoritesRepo: sourceFavRepo, progressRepo: sourceProgressRepo, settingsStore: sourceSettings)
        let backup = try await sourceService.exportAll()

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decodedBackup = try decoder.decode(PortableBackup.self, from: data)

        let destContainer = try makeContainer()
        let destFavRepo = SwiftDataFavoritesRepository(modelContainer: destContainer)
        let destProgressRepo = SwiftDataProgressRepository(modelContainer: destContainer)
        let destSettings = InMemoryKeyValueStore()

        let destService = LiveDataPortabilityService(favoritesRepo: destFavRepo, progressRepo: destProgressRepo, settingsStore: destSettings)
        let result = try await destService.importAll(decodedBackup)

        #expect(result.favoritesImported == 1)
        #expect(result.progressRecordsImported == 1)
        #expect(result.settingsImported == 1)

        let destFavs = await destFavRepo.all()
        #expect(destFavs.count == 1)
        #expect(destFavs[0].id == "tt111")
        #expect(destFavs[0].title == "Test Movie")

        let destProgress = await destProgressRepo.get(mediaId: "tt222", episodeId: "s1e1")
        #expect(destProgress != nil)
        #expect(destProgress?.currentTime == 1200)

        #expect(destSettings.string(forKey: "debridflix_preferred_codec") == "H265")
    }

    @Test func doubleImportDoesNotDuplicate() async throws {
        let container = try makeContainer()
        let favRepo = SwiftDataFavoritesRepository(modelContainer: container)
        let progressRepo = SwiftDataProgressRepository(modelContainer: container)
        let settings = InMemoryKeyValueStore()
        let service = LiveDataPortabilityService(favoritesRepo: favRepo, progressRepo: progressRepo, settingsStore: settings)

        let backup = PortableBackup(
            version: 1, exportedAt: .now, sourceProvider: "test",
            favorites: [PortableFavorite(mediaId: "tt1", title: "M", overview: "O", posterPath: nil, backdropPath: nil, mediaType: "movie", releaseYear: 2024, voteAverage: 7.0, genreIds: [], dateAdded: .now)],
            watchProgress: [], settings: [:]
        )

        let r1 = try await service.importAll(backup)
        #expect(r1.favoritesImported == 1)

        let r2 = try await service.importAll(backup)
        #expect(r2.favoritesImported == 0)
        #expect(r2.skippedDuplicates == 1)

        let all = await favRepo.all()
        #expect(all.count == 1)
    }
}
