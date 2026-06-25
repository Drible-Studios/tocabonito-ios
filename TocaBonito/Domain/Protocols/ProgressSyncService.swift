import Foundation

protocol ProgressSyncService: Sendable {
    func startObserving() async
    func stopObserving() async
    func syncProgress(_ progress: WatchProgress) async
}
