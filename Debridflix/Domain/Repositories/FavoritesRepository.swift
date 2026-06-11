import Foundation

protocol FavoritesRepository: Sendable {
    func all() async -> [MediaItem]
    func add(_ item: MediaItem) async
    func remove(id: String) async
    func isFavorite(id: String) async -> Bool
}
