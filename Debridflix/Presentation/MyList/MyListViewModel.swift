import SwiftUI

@Observable @MainActor
final class MyListViewModel {
    private let favoritesRepository: any FavoritesRepository

    var favorites: [MediaItem] = []
    var isLoading = true

    init(favoritesRepository: any FavoritesRepository) {
        self.favoritesRepository = favoritesRepository
    }

    func loadFavorites() async {
        isLoading = true
        favorites = await favoritesRepository.all()
        isLoading = false
    }

    func removeFavorite(id: String) async {
        await favoritesRepository.remove(id: id)
        favorites.removeAll { $0.id == id }
    }
}
