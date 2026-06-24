// DebridflixTests/Data/Downloads/DownloadRepositoryTests.swift
import Testing
import SwiftData
@testable import Debridflix

@Suite("SwiftDataDownloadRepository")
struct DownloadRepositoryTests {

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([DownloadRecord.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    private func makeRecord(mediaId: String = "tt1234", episodeId: String? = nil, state: DownloadState = .queued) -> DownloadRecord {
        let record = DownloadRecord(
            downloadId: "\(mediaId)_\(episodeId ?? "movie")_abc123",
            mediaId: mediaId,
            episodeId: episodeId,
            seasonNumber: nil,
            episodeNumber: nil,
            title: "Test Movie",
            posterPath: nil,
            backdropPath: nil,
            mediaTypeRaw: "movie",
            quality: "1080p",
            source: "WEB-DL",
            codec: "H265",
            infoHash: "abc123",
            fileIndex: 0,
            resolverURL: nil,
            estimatedBytes: 4_000_000_000,
            priority: .userInitiated,
            allowedOnCellular: false
        )
        record.stateRaw = state.rawValue
        return record
    }

    @Test func saveAndRetrieve() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        let record = makeRecord()
        try await repo.save(record)

        let fetched = await repo.get(downloadId: record.downloadId)
        #expect(fetched != nil)
        #expect(fetched?.mediaId == "tt1234")
    }

    @Test func getByMedia() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        let record = makeRecord(mediaId: "tt5678", episodeId: "s1e1")
        try await repo.save(record)

        let found = await repo.getByMedia(mediaId: "tt5678", episodeId: "s1e1")
        #expect(found != nil)

        let notFound = await repo.getByMedia(mediaId: "tt5678", episodeId: "s1e2")
        #expect(notFound == nil)
    }

    @Test func allActiveFiltersCorrectly() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        try await repo.save(makeRecord(mediaId: "m1", state: .queued))
        try await repo.save(makeRecord(mediaId: "m2", state: .downloading))
        try await repo.save(makeRecord(mediaId: "m3", state: .resolving))
        try await repo.save(makeRecord(mediaId: "m4", state: .completed))
        try await repo.save(makeRecord(mediaId: "m5", state: .failed))

        let active = await repo.allActive()
        #expect(active.count == 3)
    }

    @Test func updateState() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        let record = makeRecord(mediaId: "m1", state: .queued)
        try await repo.save(record)

        try await repo.updateState(downloadId: record.downloadId, state: .resolving)
        let updated = await repo.get(downloadId: record.downloadId)
        #expect(updated?.state == .resolving)
    }

    @Test func updateProgress() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        let record = makeRecord()
        try await repo.save(record)

        try await repo.updateProgress(downloadId: record.downloadId, progress: 0.5, bytesWritten: 2_000_000_000, speed: 10_000_000)
        let updated = await repo.get(downloadId: record.downloadId)
        #expect(updated?.progress == 0.5)
        #expect(updated?.bytesWritten == 2_000_000_000)
    }

    @Test func delete() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        let record = makeRecord()
        try await repo.save(record)
        try await repo.delete(downloadId: record.downloadId)

        let gone = await repo.get(downloadId: record.downloadId)
        #expect(gone == nil)
    }

    @Test func totalStorageUsed() async throws {
        let container = try makeContainer()
        let repo = SwiftDataDownloadRepository(modelContainer: container)

        let r1 = makeRecord(mediaId: "m1", state: .completed)
        r1.totalBytes = 1_000_000_000
        let r2 = makeRecord(mediaId: "m2", state: .completed)
        r2.totalBytes = 2_000_000_000
        let r3 = makeRecord(mediaId: "m3", state: .downloading)
        r3.totalBytes = 3_000_000_000

        try await repo.save(r1)
        try await repo.save(r2)
        try await repo.save(r3)

        let used = await repo.totalStorageUsed()
        #expect(used == 3_000_000_000) // only completed count
    }
}
