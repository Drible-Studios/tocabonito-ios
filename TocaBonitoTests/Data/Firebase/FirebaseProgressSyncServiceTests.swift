import Testing
import Foundation
@testable import TocaBonito

@Suite("FirebaseProgressSyncService")
struct FirebaseProgressSyncServiceTests {

    private func makeMediaItem() -> MediaItem {
        MediaItem(
            id: "movie-100",
            title: "Test Movie",
            overview: "Overview",
            posterPath: "/poster.jpg",
            backdropPath: nil,
            mediaType: .movie,
            releaseYear: 2024,
            voteAverage: 7.5,
            genreIds: [28]
        )
    }

    private func makeSUT(debounceInterval: TimeInterval = 0.1) -> (FirebaseProgressSyncService, MockFirestoreProgressClient, MockProgressRepository) {
        let client = MockFirestoreProgressClient()
        let repo = MockProgressRepository()
        let service = FirebaseProgressSyncService(
            firestoreClient: client,
            progressRepo: repo,
            debounceInterval: debounceInterval
        )
        return (service, client, repo)
    }

    @Test func syncProgressWritesToFirestore() async {
        let (service, client, _) = makeSUT()
        let progress = WatchProgress(
            id: "movie-100",
            mediaItem: makeMediaItem(),
            currentTime: 300,
            duration: 7200,
            lastWatched: Date(),
            episodeId: nil
        )

        await service.syncProgress(progress)
        try? await Task.sleep(for: .milliseconds(150))

        #expect(client.upsertCallCount == 1)
        #expect(client.documents["movie-100"]?.currentTime == 300)
    }

    @Test func debouncesContinuousWrites() async {
        let (service, client, _) = makeSUT(debounceInterval: 0.2)
        let media = makeMediaItem()

        for seconds in stride(from: 10.0, through: 60.0, by: 10.0) {
            let progress = WatchProgress(
                id: "movie-100",
                mediaItem: media,
                currentTime: seconds,
                duration: 7200,
                lastWatched: Date(),
                episodeId: nil
            )
            await service.syncProgress(progress)
        }

        try? await Task.sleep(for: .milliseconds(300))
        #expect(client.upsertCallCount == 1)
        #expect(client.documents["movie-100"]?.currentTime == 60.0)
    }

    @Test func remoteProgressUpdatesLocalWhenNewer() async {
        let (service, client, repo) = makeSUT()
        let oldDate = Date(timeIntervalSinceNow: -3600)
        let media = makeMediaItem()
        let localProgress = WatchProgress(
            id: "movie-100",
            mediaItem: media,
            currentTime: 100,
            duration: 7200,
            lastWatched: oldDate,
            episodeId: nil
        )
        await repo.save(progress: localProgress)
        await service.startObserving()

        let remoteDoc = FirestoreProgressDocument(
            progressId: "movie-100",
            mediaId: "movie-100",
            episodeId: nil,
            currentTime: 500,
            duration: 7200,
            lastWatchedAt: Date(),
            mediaTitle: "Test Movie",
            mediaType: "movie",
            updatedAt: Date()
        )
        client.simulateRemoteUpsert(remoteDoc)

        try? await Task.sleep(for: .milliseconds(150))
        let saved = await repo.get(mediaId: "movie-100", episodeId: nil)
        #expect(saved?.currentTime == 500)
    }

    @Test func remoteProgressIgnoredWhenOlder() async {
        let (service, client, repo) = makeSUT()
        let media = makeMediaItem()
        let localProgress = WatchProgress(
            id: "movie-100",
            mediaItem: media,
            currentTime: 500,
            duration: 7200,
            lastWatched: Date(),
            episodeId: nil
        )
        await repo.save(progress: localProgress)
        await service.startObserving()

        let oldDoc = FirestoreProgressDocument(
            progressId: "movie-100",
            mediaId: "movie-100",
            episodeId: nil,
            currentTime: 100,
            duration: 7200,
            lastWatchedAt: Date(timeIntervalSinceNow: -3600),
            mediaTitle: "Test Movie",
            mediaType: "movie",
            updatedAt: Date(timeIntervalSinceNow: -3600)
        )
        client.simulateRemoteUpsert(oldDoc)

        try? await Task.sleep(for: .milliseconds(150))
        let saved = await repo.get(mediaId: "movie-100", episodeId: nil)
        #expect(saved?.currentTime == 500)
    }

    @Test func noSyncLoopOnRemoteUpdate() async {
        let (service, client, _) = makeSUT()
        await service.startObserving()

        let doc = FirestoreProgressDocument(
            progressId: "movie-200",
            mediaId: "movie-200",
            episodeId: nil,
            currentTime: 300,
            duration: 7200,
            lastWatchedAt: Date(),
            mediaTitle: "Remote Movie",
            mediaType: "movie",
            updatedAt: Date()
        )
        client.simulateRemoteUpsert(doc)

        try? await Task.sleep(for: .milliseconds(150))
        #expect(client.upsertCallCount == 0)
    }
}
