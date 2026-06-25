import FirebaseAuth
import FirebaseFirestore
import Foundation

final class LiveFirestoreFavoritesClient: FirestoreFavoritesClient, @unchecked Sendable {
    private let db = Firestore.firestore()

    private var collectionRef: CollectionReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return db.collection("users").document(uid).collection("favorites")
    }

    func add(favorite: FirestoreFavoriteDocument) async throws {
        guard let ref = collectionRef else { return }
        let data: [String: Any] = [
            "mediaId": favorite.mediaId,
            "title": favorite.title,
            "overview": favorite.overview,
            "posterPath": favorite.posterPath as Any,
            "backdropPath": favorite.backdropPath as Any,
            "mediaType": favorite.mediaType,
            "releaseYear": favorite.releaseYear,
            "voteAverage": favorite.voteAverage,
            "genreIds": favorite.genreIds,
            "dateAdded": Timestamp(date: favorite.dateAdded),
            "updatedAt": Timestamp(date: favorite.updatedAt),
        ]
        try await ref.document(favorite.mediaId).setData(data)
    }

    func remove(id: String) async throws {
        guard let ref = collectionRef else { return }
        try await ref.document(id).delete()
    }

    func observeChanges() -> AsyncStream<[FirestoreChangeType]> {
        AsyncStream { [weak self] continuation in
            guard let ref = self?.collectionRef else {
                continuation.finish()
                return
            }
            nonisolated(unsafe) var listenerRef: (any ListenerRegistration)?
            listenerRef = ref.addSnapshotListener { snapshot, _ in
                guard let snapshot else { return }
                var changes: [FirestoreChangeType] = []
                for diff in snapshot.documentChanges {
                    let data = diff.document.data()
                    switch diff.type {
                    case .added, .modified:
                        let doc = FirestoreFavoriteDocument(
                            mediaId: data["mediaId"] as? String ?? diff.document.documentID,
                            title: data["title"] as? String ?? "",
                            overview: data["overview"] as? String ?? "",
                            posterPath: data["posterPath"] as? String,
                            backdropPath: data["backdropPath"] as? String,
                            mediaType: data["mediaType"] as? String ?? "movie",
                            releaseYear: data["releaseYear"] as? Int ?? 0,
                            voteAverage: data["voteAverage"] as? Double ?? 0,
                            genreIds: data["genreIds"] as? [Int] ?? [],
                            dateAdded: (data["dateAdded"] as? Timestamp)?.dateValue() ?? Date(),
                            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
                        )
                        changes.append(diff.type == .added ? .added(doc) : .modified(doc))
                    case .removed:
                        changes.append(.removed(diff.document.documentID))
                    @unknown default:
                        break
                    }
                }
                if !changes.isEmpty {
                    continuation.yield(changes)
                }
            }
            continuation.onTermination = { @Sendable _ in listenerRef?.remove() }
        }
    }
}
