import Foundation
import SwiftData

@ModelActor
actor SwiftDataFavoritesRepository: FavoritesRepository {
    func all() async -> [MediaItem] {
        let descriptor = FetchDescriptor<FavoriteItem>(
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )
        let items = (try? modelContext.fetch(descriptor)) ?? []
        return items.map { $0.toMediaItem() }
    }

    func add(_ item: MediaItem) async {
        let favorite = FavoriteItem.from(item)
        modelContext.insert(favorite)
        try? modelContext.save()
    }

    func remove(id: String) async {
        let descriptor = FetchDescriptor<FavoriteItem>(
            predicate: #Predicate { $0.mediaId == id }
        )
        if let existing = try? modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            try? modelContext.save()
        }
    }

    func isFavorite(id: String) async -> Bool {
        let descriptor = FetchDescriptor<FavoriteItem>(
            predicate: #Predicate { $0.mediaId == id }
        )
        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        return count > 0
    }
}
