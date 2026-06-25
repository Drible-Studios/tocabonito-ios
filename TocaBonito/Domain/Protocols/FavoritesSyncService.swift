import Foundation

protocol FavoritesSyncService: Sendable {
    func startObserving() async
    func stopObserving() async
    func syncAdded(_ item: MediaItem) async
    func syncRemoved(id: String) async
}
