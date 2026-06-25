import Foundation

final class MockFirestoreFavoritesClient: FirestoreFavoritesClient, @unchecked Sendable {
    var documents: [String: FirestoreFavoriteDocument] = [:]
    var addCallCount = 0
    var removeCallCount = 0
    private var changeContinuation: AsyncStream<[FirestoreChangeType]>.Continuation?

    func add(favorite: FirestoreFavoriteDocument) async throws {
        documents[favorite.mediaId] = favorite
        addCallCount += 1
    }

    func remove(id: String) async throws {
        documents.removeValue(forKey: id)
        removeCallCount += 1
    }

    func observeChanges() -> AsyncStream<[FirestoreChangeType]> {
        AsyncStream { continuation in
            self.changeContinuation = continuation
        }
    }

    func simulateRemoteAdd(_ doc: FirestoreFavoriteDocument) {
        changeContinuation?.yield([.added(doc)])
    }

    func simulateRemoteRemove(id: String) {
        changeContinuation?.yield([.removed(id)])
    }
}
