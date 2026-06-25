import FirebaseAuth
import FirebaseFirestore
import Foundation

final class LiveFirestoreProgressClient: FirestoreProgressClient, @unchecked Sendable {
    private let db = Firestore.firestore()

    private var collectionRef: CollectionReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return db.collection("users").document(uid).collection("progress")
    }

    func upsert(progress: FirestoreProgressDocument) async throws {
        guard let ref = collectionRef else { return }
        let data: [String: Any] = [
            "progressId": progress.progressId,
            "mediaId": progress.mediaId,
            "episodeId": progress.episodeId as Any,
            "currentTime": progress.currentTime,
            "duration": progress.duration,
            "lastWatchedAt": Timestamp(date: progress.lastWatchedAt),
            "mediaTitle": progress.mediaTitle,
            "mediaType": progress.mediaType,
            "updatedAt": Timestamp(date: progress.updatedAt),
        ]
        try await ref.document(progress.progressId).setData(data, merge: true)
    }

    func observeChanges() -> AsyncStream<[FirestoreProgressChangeType]> {
        AsyncStream { [weak self] continuation in
            guard let ref = self?.collectionRef else {
                continuation.finish()
                return
            }
            nonisolated(unsafe) var listenerRef: (any ListenerRegistration)?
            listenerRef = ref.addSnapshotListener { snapshot, _ in
                guard let snapshot else { return }
                var changes: [FirestoreProgressChangeType] = []
                for diff in snapshot.documentChanges {
                    let data = diff.document.data()
                    switch diff.type {
                    case .added, .modified:
                        let doc = FirestoreProgressDocument(
                            progressId: data["progressId"] as? String ?? diff.document.documentID,
                            mediaId: data["mediaId"] as? String ?? "",
                            episodeId: data["episodeId"] as? String,
                            currentTime: data["currentTime"] as? Double ?? 0,
                            duration: data["duration"] as? Double ?? 0,
                            lastWatchedAt: (data["lastWatchedAt"] as? Timestamp)?.dateValue() ?? Date(),
                            mediaTitle: data["mediaTitle"] as? String ?? "",
                            mediaType: data["mediaType"] as? String ?? "movie",
                            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
                        )
                        changes.append(.upserted(doc))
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
