import Foundation

protocol ProgressRepository: Sendable {
    func save(progress: WatchProgress) async
    func get(mediaId: String, episodeId: String?) async -> WatchProgress?
    func continueWatching() async -> [WatchProgress]
    func markFinished(mediaId: String, episodeId: String?) async
}
