import Foundation
import SwiftData

@ModelActor
actor SwiftDataProgressRepository: ProgressRepository {
    func save(progress: WatchProgress) async {
        let progressId = makeId(mediaId: progress.mediaItem.id, episodeId: progress.episodeId)
        let descriptor = FetchDescriptor<WatchProgressRecord>(
            predicate: #Predicate { $0.progressId == progressId }
        )

        if let existing = try? modelContext.fetch(descriptor).first {
            existing.currentTime = progress.currentTime
            existing.duration = progress.duration
            existing.lastWatched = progress.lastWatched
        } else {
            let record = WatchProgressRecord.from(
                WatchProgress(
                    id: progressId,
                    mediaItem: progress.mediaItem,
                    currentTime: progress.currentTime,
                    duration: progress.duration,
                    lastWatched: progress.lastWatched,
                    episodeId: progress.episodeId
                )
            )
            modelContext.insert(record)
        }
        try? modelContext.save()
    }

    func get(mediaId: String, episodeId: String?) async -> WatchProgress? {
        let progressId = makeId(mediaId: mediaId, episodeId: episodeId)
        let descriptor = FetchDescriptor<WatchProgressRecord>(
            predicate: #Predicate { $0.progressId == progressId }
        )
        guard let record = try? modelContext.fetch(descriptor).first else { return nil }
        return record.toWatchProgress()
    }

    func continueWatching() async -> [WatchProgress] {
        let descriptor = FetchDescriptor<WatchProgressRecord>(
            sortBy: [SortDescriptor(\.lastWatched, order: .reverse)]
        )
        let records = (try? modelContext.fetch(descriptor)) ?? []
        return records
            .map { $0.toWatchProgress() }
            .filter { $0.shouldShowInContinueWatching }
    }

    func markFinished(mediaId: String, episodeId: String?) async {
        let progressId = makeId(mediaId: mediaId, episodeId: episodeId)
        let descriptor = FetchDescriptor<WatchProgressRecord>(
            predicate: #Predicate { $0.progressId == progressId }
        )
        if let existing = try? modelContext.fetch(descriptor).first {
            existing.currentTime = existing.duration
            try? modelContext.save()
        }
    }

    private func makeId(mediaId: String, episodeId: String?) -> String {
        if let episodeId {
            return "\(mediaId)_\(episodeId)"
        }
        return mediaId
    }
}
