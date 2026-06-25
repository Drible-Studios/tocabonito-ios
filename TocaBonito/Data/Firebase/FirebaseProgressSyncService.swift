import Foundation

actor FirebaseProgressSyncService: ProgressSyncService {
    private let firestoreClient: any FirestoreProgressClient
    private let progressRepo: any ProgressRepository
    private let debounceInterval: TimeInterval
    private var observeTask: Task<Void, Never>?
    private var debounceTimers: [String: Task<Void, Never>] = [:]
    private var pendingProgress: [String: WatchProgress] = [:]
    private var suppressedIds: Set<String> = []

    init(
        firestoreClient: any FirestoreProgressClient,
        progressRepo: any ProgressRepository,
        debounceInterval: TimeInterval = 30.0
    ) {
        self.firestoreClient = firestoreClient
        self.progressRepo = progressRepo
        self.debounceInterval = debounceInterval
    }

    func syncProgress(_ progress: WatchProgress) {
        guard !suppressedIds.contains(progress.id) else { return }
        pendingProgress[progress.id] = progress
        debounceTimers[progress.id]?.cancel()
        let interval = debounceInterval
        debounceTimers[progress.id] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(interval))
            guard !Task.isCancelled else { return }
            await self?.flushProgress(id: progress.id)
        }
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
        for timer in debounceTimers.values { timer.cancel() }
        debounceTimers.removeAll()
    }

    private func flushProgress(id: String) {
        guard let progress = pendingProgress.removeValue(forKey: id) else { return }
        debounceTimers.removeValue(forKey: id)
        let doc = FirestoreProgressDocument(
            progressId: progress.id,
            mediaId: progress.mediaItem.id,
            episodeId: progress.episodeId,
            currentTime: progress.currentTime,
            duration: progress.duration,
            lastWatchedAt: progress.lastWatched,
            mediaTitle: progress.mediaItem.title,
            mediaType: progress.mediaItem.mediaType.rawValue,
            updatedAt: Date()
        )
        Task { [weak self] in
            guard let self else { return }
            try? await self.firestoreClient.upsert(progress: doc)
        }
    }

    private func handleRemoteChanges(_ changes: [FirestoreProgressChangeType]) {
        for change in changes {
            switch change {
            case .upserted(let doc):
                suppressedIds.insert(doc.progressId)
                Task { [weak self] in
                    guard let self else { return }
                    let local = await progressRepo.get(mediaId: doc.mediaId, episodeId: doc.episodeId)
                    if let local, local.lastWatched >= doc.lastWatchedAt {
                        await self.removeSuppression(id: doc.progressId)
                        return
                    }
                    let mediaItem = MediaItem(
                        id: doc.mediaId,
                        title: doc.mediaTitle,
                        overview: "",
                        posterPath: nil,
                        backdropPath: nil,
                        mediaType: MediaType(rawValue: doc.mediaType) ?? .movie,
                        releaseYear: 0,
                        voteAverage: 0,
                        genreIds: []
                    )
                    let progress = WatchProgress(
                        id: doc.progressId,
                        mediaItem: mediaItem,
                        currentTime: doc.currentTime,
                        duration: doc.duration,
                        lastWatched: doc.lastWatchedAt,
                        episodeId: doc.episodeId
                    )
                    await progressRepo.save(progress: progress)
                    await self.removeSuppression(id: doc.progressId)
                }
            case .removed:
                break
            }
        }
    }

    private func removeSuppression(id: String) {
        suppressedIds.remove(id)
    }
}
