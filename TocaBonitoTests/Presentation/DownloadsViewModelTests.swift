import Testing
import Foundation
@testable import TocaBonito

@Suite("DownloadsViewModel")
@MainActor
struct DownloadsViewModelTests {

    private func makeViewModel() async -> (DownloadsViewModel, DownloadManager, MockDownloadRepository) {
        let repo = MockDownloadRepository()
        let fileStorage = MockFileStorageRepository()
        let manager = DownloadManager(
            downloadRepo: repo,
            fileStorage: fileStorage,
            verifier: AVAssetIntegrityVerifier(),
            networkObserver: NetworkObserver(),
            rateLimiter: RDRateLimiter(maxTokens: 100, refillInterval: 1)
        )
        await manager.setupSession(streamRepo: MockStreamRepository())
        let vm = DownloadsViewModel(downloadManager: manager)
        return (vm, manager, repo)
    }

    private func makeRecord(id: String = "test_movie_abc", state: DownloadState = .queued) -> DownloadRecord {
        let record = DownloadRecord(
            downloadId: id,
            mediaId: "tt123",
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
            infoHash: "hash123",
            fileIndex: 0,
            resolverURL: nil,
            estimatedBytes: 2_500_000_000,
            priority: .userInitiated,
            allowedOnCellular: true
        )
        record.stateRaw = state.rawValue
        return record
    }

    // MARK: - Bug 9: Cancel confirmation

    @Test func requestCancelSetsConfirmationState() async {
        let (vm, _, _) = await makeViewModel()

        vm.requestCancel(downloadId: "some_id")

        #expect(vm.showCancelConfirmation == true)
        #expect(vm.pendingCancelId == "some_id")
    }

    @Test func confirmCancelRemovesDownload() async throws {
        let (vm, _, repo) = await makeViewModel()
        let record = makeRecord(id: "cancel_me", state: .downloading)
        try await repo.save(record)

        vm.requestCancel(downloadId: "cancel_me")
        await vm.confirmCancel()

        #expect(vm.pendingCancelId == nil)
        let remaining = await repo.get(downloadId: "cancel_me")
        #expect(remaining == nil)
    }

    @Test func confirmCancelWithNoPendingIdDoesNothing() async {
        let (vm, _, _) = await makeViewModel()
        vm.pendingCancelId = nil

        await vm.confirmCancel()
        // No crash = success
    }

    // MARK: - Bug 2: Value types returned

    @Test func refreshReturnsSortedDownloadItems() async throws {
        let (vm, _, repo) = await makeViewModel()
        let downloading = makeRecord(id: "dl_1", state: .downloading)
        let failed = makeRecord(id: "dl_2", state: .failed)
        let queued = makeRecord(id: "dl_3", state: .queued)
        try await repo.save(downloading)
        try await repo.save(failed)
        try await repo.save(queued)

        await vm.refresh()

        #expect(vm.downloads.count == 3)
        #expect(vm.downloads[0].state == .downloading)
    }

    @Test func removeDeletesCompletedDownload() async throws {
        let (vm, _, repo) = await makeViewModel()
        let completed = makeRecord(id: "done_1", state: .completed)
        try await repo.save(completed)

        await vm.remove(downloadId: "done_1")

        let remaining = await repo.get(downloadId: "done_1")
        #expect(remaining == nil)
    }

    @Test func retryResetsFailureCount() async throws {
        let (vm, _, repo) = await makeViewModel()
        let failed = makeRecord(id: "retry_1", state: .failed)
        failed.failureCount = 3
        try await repo.save(failed)

        await vm.retry(downloadId: "retry_1")

        try await Task.sleep(for: .seconds(1))
        let updated = await repo.get(downloadId: "retry_1")
        #expect(updated?.failureCount == 0)
    }
}
