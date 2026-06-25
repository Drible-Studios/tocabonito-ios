import Foundation

final class MockFirestoreProgressClient: FirestoreProgressClient, @unchecked Sendable {
    var documents: [String: FirestoreProgressDocument] = [:]
    var upsertCallCount = 0
    private var changeContinuation: AsyncStream<[FirestoreProgressChangeType]>.Continuation?

    func upsert(progress: FirestoreProgressDocument) async throws {
        documents[progress.progressId] = progress
        upsertCallCount += 1
    }

    func observeChanges() -> AsyncStream<[FirestoreProgressChangeType]> {
        AsyncStream { continuation in
            self.changeContinuation = continuation
        }
    }

    func simulateRemoteUpsert(_ doc: FirestoreProgressDocument) {
        changeContinuation?.yield([.upserted(doc)])
    }

    func simulateRemoteRemove(id: String) {
        changeContinuation?.yield([.removed(id)])
    }
}
