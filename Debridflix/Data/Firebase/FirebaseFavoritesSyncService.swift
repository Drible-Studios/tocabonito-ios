import Foundation

actor FirebaseFavoritesSyncService: FavoritesSyncService {
    private let firestoreClient: any FirestoreFavoritesClient
    private let favoritesRepo: any FavoritesRepository
    private var observeTask: Task<Void, Never>?
    private var suppressedIds: Set<String> = []

    init(firestoreClient: any FirestoreFavoritesClient, favoritesRepo: any FavoritesRepository) {
        self.firestoreClient = firestoreClient
        self.favoritesRepo = favoritesRepo
    }

    func syncAdded(_ item: MediaItem) async {
        guard !suppressedIds.contains(item.id) else { return }
        let doc = FirestoreFavoriteDocument(
            mediaId: item.id,
            title: item.title,
            overview: item.overview,
            posterPath: item.posterPath,
            backdropPath: item.backdropPath,
            mediaType: item.mediaType.rawValue,
            releaseYear: item.releaseYear,
            voteAverage: item.voteAverage,
            genreIds: item.genreIds,
            dateAdded: Date(),
            updatedAt: Date()
        )
        try? await firestoreClient.add(favorite: doc)
    }

    func syncRemoved(id: String) async {
        guard !suppressedIds.contains(id) else { return }
        try? await firestoreClient.remove(id: id)
    }

    func startObserving() {
        guard observeTask == nil else { return }
        let stream = firestoreClient.observeChanges()
        observeTask = Task { [weak self] in
            for await changes in stream {
                guard let self else { return }
                await self.handleRemoteChanges(changes)
            }
        }
    }

    func stopObserving() {
        observeTask?.cancel()
        observeTask = nil
    }

    private func handleRemoteChanges(_ changes: [FirestoreChangeType]) async {
        for change in changes {
            switch change {
            case .added(let doc), .modified(let doc):
                suppressedIds.insert(doc.mediaId)
                let item = MediaItem(
                    id: doc.mediaId,
                    title: doc.title,
                    overview: doc.overview,
                    posterPath: doc.posterPath,
                    backdropPath: doc.backdropPath,
                    mediaType: MediaType(rawValue: doc.mediaType) ?? .movie,
                    releaseYear: doc.releaseYear,
                    voteAverage: doc.voteAverage,
                    genreIds: doc.genreIds
                )
                await favoritesRepo.add(item)
                suppressedIds.remove(doc.mediaId)
            case .removed(let id):
                suppressedIds.insert(id)
                await favoritesRepo.remove(id: id)
                suppressedIds.remove(id)
            }
        }
    }
}
