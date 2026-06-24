import Foundation

final class MockFavoritesRepository: FavoritesRepository, Sendable {
    func all() async -> [MediaItem] { [] }
    func add(_ item: MediaItem) async {}
    func remove(id: String) async {}
    func isFavorite(id: String) async -> Bool { false }
}
