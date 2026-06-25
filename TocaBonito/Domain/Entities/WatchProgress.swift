import Foundation

struct WatchProgress: Sendable, Identifiable {
    let id: String
    let mediaItem: MediaItem
    let currentTime: TimeInterval
    let duration: TimeInterval
    let lastWatched: Date
    let episodeId: String?

    var percentComplete: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }

    var shouldShowInContinueWatching: Bool {
        currentTime > 120 && percentComplete < 0.9
    }

    var isFinished: Bool {
        percentComplete >= 0.9
    }
}
