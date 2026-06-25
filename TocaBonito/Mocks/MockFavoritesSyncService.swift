import Foundation

actor MockFavoritesSyncService: FavoritesSyncService {
    var isObserving = false
    var addedItems: [MediaItem] = []
    var removedIds: [String] = []

    func startObserving() { isObserving = true }
    func stopObserving() { isObserving = false }
    func syncAdded(_ item: MediaItem) { addedItems.append(item) }
    func syncRemoved(id: String) { removedIds.append(id) }
}
