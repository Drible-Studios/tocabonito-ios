import Foundation

actor MockFavoritesRepository: FavoritesRepository {
    private var items: [MediaItem] = []

    func all() async -> [MediaItem] { items }

    func add(_ item: MediaItem) async {
        items.append(item)
    }

    func remove(id: String) async {
        items.removeAll { $0.id == id }
    }

    func isFavorite(id: String) async -> Bool {
        items.contains { $0.id == id }
    }
}
