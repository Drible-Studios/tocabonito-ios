import Foundation

actor MockProgressSyncService: ProgressSyncService {
    var isObserving = false
    var syncedProgress: [WatchProgress] = []

    func startObserving() { isObserving = true }
    func stopObserving() { isObserving = false }
    func syncProgress(_ progress: WatchProgress) { syncedProgress.append(progress) }
}
