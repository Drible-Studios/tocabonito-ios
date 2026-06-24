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

    private func makeRecord(id: String = "test_movie_abc123", mediaId: String = "tt123", state: DownloadState = .queued) -> DownloadRecord {
        let record = DownloadRecord(
            downloadId: id,
            mediaId: mediaId,
            episodeId: nil,
            seasonNumber: nil,
            episodeNumber: nil,
            title: "Test Movie",
            posterPath: nil,
            backdropPath: nil,
            mediaTypeRaw: "movie",
            quality: "1080p",
            source: "WEB-DL",
            codec: "H265",
            infoHash: "abc123def456",
            fileIndex: 0,
            resolverURL: "https://torrentio.strem.fun/resolve/test",
            estimatedBytes: 2_500_000_000,
            priority: .userInitiated,
            allowedOnCellular: true
        )
        record.stateRaw = state.rawValue
        return record
    }

    // MARK: - handleStalledRecords

    @Test func handleStalledRecordsResetsResolvingToQueued() async throws {
        let (manager, repo, _) = await makeManager()
        let record = makeRecord(state: .resolving)
        try await repo.save(record)

        await manager.setupSession(streamRepo: MockStreamRepository())
        await manager.handleStalledRecords()

        let updated = await repo.get(downloadId: record.downloadId)
        #expect(updated?.state == .queued)
    }

    @Test func handleStalledRecordsResetsDownloadingWhenNoActiveTasks() async throws {
        let (manager, repo, _) = await makeManager()
        let record = makeRecord(state: .downloading)
        try await repo.save(record)

        await manager.setupSession(streamRepo: MockStreamRepository())
        // No active tasks (fresh session), so .downloading records should reset
        await manager.handleStalledRecords()

        let updated = await repo.get(downloadId: record.downloadId)
        #expect(updated?.state == .queued)
    }

    @Test func handleStalledRecordsDoesNotResetCompletedOrFailed() async throws {
        let (manager, repo, _) = await makeManager()
        let completed = makeRecord(id: "completed_1", state: .completed)
        let failed = makeRecord(id: "failed_1", state: .failed)
        try await repo.save(completed)
        try await repo.save(failed)

        await manager.setupSession(streamRepo: MockStreamRepository())
        await manager.handleStalledRecords()

        let updatedCompleted = await repo.get(downloadId: "completed_1")
        let updatedFailed = await repo.get(downloadId: "failed_1")
        #expect(updatedCompleted?.state == .completed)
        #expect(updatedFailed?.state == .failed)
    }

    // MARK: - enqueue and processQueue

    @Test func enqueueStartsDownloadWhenSessionConfigured() async throws {
        let (manager, repo, _) = await makeManager()
        await manager.setupSession(streamRepo: MockStreamRepository())

        let record = makeRecord()
        try await manager.enqueue(record: record)

        // Give processQueue time to run startDownload
        try await Task.sleep(for: .seconds(2))

        let updated = await repo.get(downloadId: record.downloadId)
        // Should have progressed past .queued (to .resolving or .downloading)
        #expect(updated?.state != .queued)
    }

    @Test func enqueueDoesNotStartWithoutSetupSession() async throws {
        let (manager, repo, _) = await makeManager()
        // No setupSession called

        let record = makeRecord()
        try await manager.enqueue(record: record)

        try await Task.sleep(for: .milliseconds(200))

        let updated = await repo.get(downloadId: record.downloadId)
        // Should stay queued because processQueue guards on streamRepo != nil
        #expect(updated?.state == .queued)
    }

    // MARK: - allDownloads returns value types

    @Test func allDownloadsReturnsDownloadItems() async throws {
        let (manager, repo, _) = await makeManager()
        let record = makeRecord()
        try await repo.save(record)

        let items = await manager.allDownloads()
        #expect(items.count == 1)
        #expect(items[0].id == record.downloadId)
        #expect(items[0].title == "Test Movie")
        #expect(items[0].quality == "1080p")
    }

    // MARK: - cancel and remove

    @Test func cancelRemovesRecordAndDecrementsCount() async throws {
        let (manager, repo, _) = await makeManager()
        let record = makeRecord(state: .queued)
        try await repo.save(record)

        try await manager.cancel(downloadId: record.downloadId)

        let items = await manager.allDownloads()
        #expect(items.isEmpty)
    }

    @Test func removeDeletesCompletedRecord() async throws {
        let (manager, repo, _) = await makeManager()
        let record = makeRecord(state: .completed)
        try await repo.save(record)

        try await manager.remove(downloadId: record.downloadId)

        let items = await manager.allDownloads()
        #expect(items.isEmpty)
    }

    // MARK: - retry

    @Test func retryResetsFailedToQueued() async throws {
        let (manager, repo, _) = await makeManager()
        let record = makeRecord(state: .failed)
        record.failureCount = 3
        record.lastError = "Network error"
        try await repo.save(record)

        await manager.setupSession(streamRepo: MockStreamRepository())
        try await manager.retry(downloadId: record.downloadId)

        let updated = await repo.get(downloadId: record.downloadId)
        #expect(updated?.state == .queued || updated?.state == .resolving || updated?.state == .downloading)
        #expect(updated?.failureCount == 0)
    }

    @Test func storageCheckRejectsWhenFull() async {
        let (manager, _, fileStorage) = await makeManager()
        fileStorage.freeSpace = 500_000_000
        fileStorage.usedBytes = 49_000_000_000

        let available = await manager.availableStorage(storageLimit: 50_000_000_000)
        #expect(available < 2_000_000_000)
    }

    // MARK: - Regression: Circuit Breaker

    @Test func circuitBreakerMarksFailedNotRequeue() async throws {
        let (manager, repo, _) = await makeManager()
        let mockStream = MockStreamRepository()
        mockStream.resolveMode = .failure(HTTPError.unavailable)
        await manager.setupSession(streamRepo: mockStream)

        // Enqueue multiple records that will all fail, tripping the breaker
        for i in 0..<4 {
            let r = makeRecord(id: "trip_\(i)_movie_hash\(i)")
            try await manager.enqueue(record: r)
        }

        // Wait for retries and circuit breaker to trip
        try await Task.sleep(for: .seconds(6))

        // At least one should be .failed (not stuck in .resolving loop)
        var failedCount = 0
        for i in 0..<4 {
            let r = await repo.get(downloadId: "trip_\(i)_movie_hash\(i)")
            if r?.state == .failed { failedCount += 1 }
            #expect(r?.state != .resolving)
        }
        #expect(failedCount > 0)
    }

    // MARK: - Regression: Stalled Records

    @Test func stalledDownloadingResetToQueuedWhenNoTasks() async throws {
        let (manager, repo, _) = await makeManager()
        await manager.setupSession(streamRepo: MockStreamRepository())

        let stuck = makeRecord(id: "stuck_movie_abc", state: .downloading)
        try await repo.save(stuck)

        await manager.handleStalledRecords()

        let updated = await repo.get(downloadId: "stuck_movie_abc")
        #expect(updated?.state == .queued)
    }

    // MARK: - Regression: Terminal Failure State

    @Test func failedDownloadReachesTerminalState() async throws {
        let (manager, repo, _) = await makeManager()
        let mockStream = MockStreamRepository()
        mockStream.resolveMode = .failure(HTTPError.unavailable)
        await manager.setupSession(streamRepo: mockStream)

        let record = makeRecord()
        try await manager.enqueue(record: record)

        // Wait for 3 retries to complete
        try await Task.sleep(for: .seconds(10))

        let updated = await repo.get(downloadId: record.downloadId)
        #expect(updated?.state == .failed)
        #expect(updated?.failureCount ?? 0 >= 3)
    }
}
