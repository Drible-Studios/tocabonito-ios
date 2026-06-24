// DebridflixTests/Data/Downloads/DownloadManagerTests.swift
import Testing
import Foundation
@testable import Debridflix

@Suite("DownloadManager")
struct DownloadManagerTests {

    private func makeManager() async -> (DownloadManager, MockDownloadRepository, MockFileStorageRepository) {
        let repo = MockDownloadRepository()
        let fileStorage = MockFileStorageRepository()
        let manager = DownloadManager(
            downloadRepo: repo,
            fileStorage: fileStorage,
            verifier: AVAssetIntegrityVerifier(),
            networkObserver: NetworkObserver(),
            rateLimiter: RDRateLimiter(maxTokens: 10, refillInterval: 60)
        )
        return (manager, repo, fileStorage)
    }

    @Test func handleStalledRecordsResetsResolvingToQueued() async throws {
        let (manager, repo, _) = await makeManager()
        let record = DownloadRecord(
            downloadId: "stalled_1",
            mediaId: "tt1",
            episodeId: nil,
            seasonNumber: nil,
            episodeNumber: nil,
            title: "Test",
            posterPath: nil,
            backdropPath: nil,
            mediaTypeRaw: "movie",
            quality: "1080p",
            source: "WEB-DL",
            codec: "H265",
            infoHash: "abc",
            fileIndex: 0,
            resolverURL: nil,
            estimatedBytes: 1000,
            priority: .userInitiated,
            allowedOnCellular: false
        )
        record.stateRaw = DownloadState.resolving.rawValue
        try await repo.save(record)

        await manager.handleStalledRecords()

        let updated = await repo.get(downloadId: "stalled_1")
        #expect(updated?.state == .queued)
    }

    @Test func storageCheckRejectsWhenFull() async {
        let (manager, _, fileStorage) = await makeManager()
        fileStorage.freeSpace = 500_000_000 // 500MB free
        fileStorage.usedBytes = 49_000_000_000 // 49GB used (limit is 50GB)

        let available = await manager.availableStorage(storageLimit: 50_000_000_000)
        #expect(available < 2_000_000_000) // less than 2GB available
    }
}
