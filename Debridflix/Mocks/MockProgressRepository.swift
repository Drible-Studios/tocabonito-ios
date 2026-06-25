import Foundation

actor MockProgressRepository: ProgressRepository {
    private var records: [String: WatchProgress] = [:]

    func save(progress: WatchProgress) async {
        let key = progress.episodeId.map { "\(progress.mediaItem.id)_\($0)" } ?? progress.mediaItem.id
        records[key] = progress
    }

    func get(mediaId: String, episodeId: String?) async -> WatchProgress? {
        let id = episodeId.map { "\(mediaId)_\($0)" } ?? mediaId
        return records[id]
    }

    func continueWatching() async -> [WatchProgress] {
        Array(records.values).sorted { $0.lastWatched > $1.lastWatched }
    }

    func markFinished(mediaId: String, episodeId: String?) async {
        let id = episodeId.map { "\(mediaId)_\($0)" } ?? mediaId
        guard let p = records[id] else { return }
        records[id] = WatchProgress(
            id: p.id,
            mediaItem: p.mediaItem,
            currentTime: p.duration,
            duration: p.duration,
            lastWatched: p.lastWatched,
            episodeId: p.episodeId
        )
    }
}
