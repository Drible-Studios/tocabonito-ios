import Foundation

struct FirestoreProgressDocument: Sendable {
    let progressId: String
    let mediaId: String
    let episodeId: String?
    let currentTime: Double
    let duration: Double
    let lastWatchedAt: Date
    let mediaTitle: String
    let mediaType: String
    let updatedAt: Date
}

enum FirestoreProgressChangeType: Sendable {
    case upserted(FirestoreProgressDocument)
    case removed(String)
}

protocol FirestoreProgressClient: Sendable {
    func upsert(progress: FirestoreProgressDocument) async throws
    func observeChanges() -> AsyncStream<[FirestoreProgressChangeType]>
}
