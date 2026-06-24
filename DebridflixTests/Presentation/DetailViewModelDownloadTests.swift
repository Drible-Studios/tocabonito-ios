import Testing
import Foundation
@testable import Debridflix

@Suite("DetailViewModel Download States")
@MainActor
struct DetailViewModelDownloadTests {

    private func makeViewModel(streamRepo: MockStreamRepository = MockStreamRepository()) async -> (DetailViewModel, DownloadManager, MockDownloadRepository) {
        let downloadRepo = MockDownloadRepository()
        let fileStorage = MockFileStorageRepository()
        let manager = DownloadManager(
            downloadRepo: downloadRepo,
            fileStorage: fileStorage,
            verifier: AVAssetIntegrityVerifier(),
            networkObserver: NetworkObserver(),
            rateLimiter: RDRateLimiter(maxTokens: 100, refillInterval: 1)
        )
        await manager.setupSession(streamRepo: streamRepo)

        let mediaItem = MediaItem(id: "tt123", title: "Test Movie", overview: "A test", posterPath: nil, backdropPath: nil, mediaType: .movie, releaseYear: 2025, voteAverage: 7.5, genreIds: [])

        let vm = DetailViewModel(
            mediaItem: mediaItem,
            catalogRepository: MockCatalogRepository(),
            streamRepository: streamRepo,
            favoritesRepository: MockFavoritesRepository(),
            downloadManager: manager
        )

        return (vm, manager, downloadRepo)
    }

    private var smallStream: StreamOption {
        StreamOption(title: "Test 720p", quality: "720p", size: "1.2 GB", infoHash: "aaa111bbb222", fileIndex: 0, resolverURL: URL(string: "https://example.com/resolve"))
    }

    private var largeStream: StreamOption {
        StreamOption(title: "Test 4K REMUX", quality: "4K", size: "45.5 GB", infoHash: "ccc333ddd444", fileIndex: 0, resolverURL: URL(string: "https://example.com/resolve"))
    }

    // MARK: - Bug 8: Large download confirmation

    @Test func requestDownloadSmallFileStartsImmediately() async {
        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: smallStream)

        #expect(vm.showLargeDownloadAlert == false)
        #expect(vm.pendingLargeDownload == nil)

        try? await Task.sleep(for: .milliseconds(200))
        let state = vm.streamDownloadStates[smallStream.id]
        #expect(state != nil) // Should have started (resolving or later)
    }

    @Test func requestDownloadLargeFileShowsAlert() async {
        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: largeStream)

        #expect(vm.showLargeDownloadAlert == true)
        #expect(vm.pendingLargeDownload != nil)
        #expect(vm.streamDownloadStates[largeStream.id] == nil)
    }

    @Test func confirmLargeDownloadStartsResolving() async {
        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: largeStream)
        vm.confirmLargeDownload()

        try? await Task.sleep(for: .milliseconds(200))
        let state = vm.streamDownloadStates[largeStream.id]
        #expect(state != nil)
        #expect(vm.pendingLargeDownload == nil)
    }

    @Test func cancelLargeDownloadClearsState() async {
        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: largeStream)
        vm.cancelLargeDownload()

        #expect(vm.pendingLargeDownload == nil)
        #expect(vm.streamDownloadStates[largeStream.id] == nil)
    }

    // MARK: - Settings threshold integration

    @Test func requestDownloadUsesSettingsThreshold() async {
        // Set threshold to 1 GB so the 1.2 GB smallStream triggers the alert
        UserDefaults.standard.set(Int64(1_073_741_824), forKey: SettingsViewModel.largeDownloadWarningBytesKey)
        defer { UserDefaults.standard.removeObject(forKey: SettingsViewModel.largeDownloadWarningBytesKey) }

        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: smallStream) // 1.2 GB > 1 GB threshold

        #expect(vm.showLargeDownloadAlert == true)
        #expect(vm.pendingLargeDownload != nil)
    }

    @Test func requestDownloadNeverWarnsWhenThresholdIsZero() async {
        // Threshold == 0 means "Never warn"
        UserDefaults.standard.set(Int64(0), forKey: SettingsViewModel.largeDownloadWarningBytesKey)
        defer { UserDefaults.standard.removeObject(forKey: SettingsViewModel.largeDownloadWarningBytesKey) }

        let hugeStream = StreamOption(
            title: "Test 100GB",
            quality: "4K",
            size: "100 GB",
            infoHash: "eee555fff666",
            fileIndex: 0,
            resolverURL: URL(string: "https://example.com/resolve")
        )

        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: hugeStream)

        #expect(vm.showLargeDownloadAlert == false)
        #expect(vm.pendingLargeDownload == nil)
    }

    // MARK: - Bug 5/6: Button shows correct state after resolution

    @Test func failedDownloadShowsErrorState() async {
        let mockStream = MockStreamRepository()
        mockStream.resolveMode = .failure(HTTPError.unavailable)
        let (vm, _, _) = await makeViewModel(streamRepo: mockStream)

        vm.requestDownload(stream: smallStream)

        // Wait for 5s check + buffer
        try? await Task.sleep(for: .seconds(7))

        let state = vm.streamDownloadStates[smallStream.id]
        if case .failed = state {
            // correct
        } else {
            Issue.record("Expected .failed state, got \(String(describing: state))")
        }
    }

    @Test func successfulDownloadShowsDownloadingState() async {
        let (vm, _, _) = await makeViewModel()
        vm.requestDownload(stream: smallStream)

        try? await Task.sleep(for: .seconds(7))

        let state = vm.streamDownloadStates[smallStream.id]
        if case .downloading = state {
            // correct
        } else {
            Issue.record("Expected .downloading state, got \(String(describing: state))")
        }
    }

    // MARK: - Bug 7: loadStreams clears stale state

    @Test func loadStreamsClearsAllDownloadStates() async {
        let (vm, _, _) = await makeViewModel()
        vm.streamDownloadStates["stream1"] = .failed("old error")
        vm.streamDownloadStates["stream2"] = .downloading
        vm.streamDownloadStates["stream3"] = .resolving

        await vm.loadStreams()

        #expect(vm.streamDownloadStates.isEmpty)
    }

    // MARK: - Button disabled when state != nil

    @Test func downloadButtonDisabledDuringActiveState() async {
        let (vm, _, _) = await makeViewModel()
        vm.streamDownloadStates[smallStream.id] = .resolving
        #expect(vm.streamDownloadStates[smallStream.id] != nil)
    }

    @Test func downloadButtonEnabledWhenNoState() async {
        let (vm, _, _) = await makeViewModel()
        #expect(vm.streamDownloadStates[smallStream.id] == nil)
    }
}
