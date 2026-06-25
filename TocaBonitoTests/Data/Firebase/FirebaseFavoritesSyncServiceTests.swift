import Testing
import Foundation
@testable import TocaBonito

@Suite("FirebaseFavoritesSyncService")
struct FirebaseFavoritesSyncServiceTests {

    private func makeSUT() -> (FirebaseFavoritesSyncService, MockFirestoreFavoritesClient, MockFavoritesRepository) {
        let client = MockFirestoreFavoritesClient()
        let repo = MockFavoritesRepository()
        let service = FirebaseFavoritesSyncService(
            firestoreClient: client,
            favoritesRepo: repo
        )
        return (service, client, repo)
    }

    @Test func syncAddedWritesToFirestore() async {
        let (service, client, _) = makeSUT()
        let item = MediaItem(
            id: "movie-123",
            title: "Test Movie",
            overview: "A test movie",
            posterPath: "/poster.jpg",
            backdropPath: "/backdrop.jpg",
            mediaType: .movie,
            releaseYear: 2024,
            voteAverage: 8.5,
            genreIds: [28, 12]
        )

        await service.syncAdded(item)

        #expect(client.addCallCount == 1)
        #expect(client.documents["movie-123"]?.title == "Test Movie")
    }

    @Test func syncRemovedDeletesFromFirestore() async {
        let (service, client, _) = makeSUT()

        await service.syncRemoved(id: "movie-456")

        #expect(client.removeCallCount == 1)
    }

    @Test func remoteAddUpdatesLocalRepo() async {
        let (service, client, repo) = makeSUT()
        await service.startObserving()

        let doc = FirestoreFavoriteDocument(
            mediaId: "remote-789",
            title: "Remote Movie",
            overview: "From another device",
            posterPath: nil,
            backdropPath: nil,
            mediaType: "movie",
            releaseYear: 2025,
            voteAverage: 7.0,
            genreIds: [35],
            dateAdded: Date(),
            updatedAt: Date()
        )
        client.simulateRemoteAdd(doc)

        try? await Task.sleep(for: .milliseconds(100))
        let all = await repo.all()
        #expect(all.contains { $0.id == "remote-789" })
    }

    @Test func remoteRemoveDeletesFromLocalRepo() async {
        let (service, client, repo) = makeSUT()
        let item = MediaItem(
            id: "to-remove",
            title: "Will Be Removed",
            overview: "",
            posterPath: nil,
            backdropPath: nil,
            mediaType: .movie,
            releaseYear: 2024,
            voteAverage: 6.0,
            genreIds: []
        )
        await repo.add(item)
        await service.startObserving()

        client.simulateRemoteRemove(id: "to-remove")

        try? await Task.sleep(for: .milliseconds(100))
        let isFav = await repo.isFavorite(id: "to-remove")
        #expect(isFav == false)
    }

    @Test func remoteAddDoesNotTriggerReupload() async {
        let (service, client, _) = makeSUT()
        await service.startObserving()

        let doc = FirestoreFavoriteDocument(
            mediaId: "no-loop",
            title: "No Loop",
            overview: "",
            posterPath: nil,
            backdropPath: nil,
            mediaType: "movie",
            releaseYear: 2025,
            voteAverage: 5.0,
            genreIds: [],
            dateAdded: Date(),
            updatedAt: Date()
        )
        client.simulateRemoteAdd(doc)

        try? await Task.sleep(for: .milliseconds(100))
        #expect(client.addCallCount == 0)
    }
}
