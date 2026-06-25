import Foundation

struct FirestoreFavoriteDocument: Sendable {
    let mediaId: String
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let mediaType: String
    let releaseYear: Int
    let voteAverage: Double
    let genreIds: [Int]
    let dateAdded: Date
    let updatedAt: Date
}

enum FirestoreChangeType: Sendable {
    case added(FirestoreFavoriteDocument)
    case modified(FirestoreFavoriteDocument)
    case removed(String)
}

protocol FirestoreFavoritesClient: Sendable {
    func add(favorite: FirestoreFavoriteDocument) async throws
    func remove(id: String) async throws
    func observeChanges() -> AsyncStream<[FirestoreChangeType]>
}
