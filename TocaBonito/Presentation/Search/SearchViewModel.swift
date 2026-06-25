import SwiftUI

@Observable @MainActor
final class SearchViewModel {
    private let catalogRepository: any CatalogRepository

    var query = ""
    var results: [MediaItem] = []
    var isSearching = false
    var errorMessage: String?
    private var searchTask: Task<Void, Never>?

    init(catalogRepository: any CatalogRepository) {
        self.catalogRepository = catalogRepository
    }

    func searchQueryChanged() {
        searchTask?.cancel()

        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            results = []
            isSearching = false
            return
        }

        isSearching = true
        searchTask = Task {
            do {
                try await Task.sleep(for: .milliseconds(500))
            } catch {
                return
            }

            do {
                let items = try await catalogRepository.search(query: query)
                if !Task.isCancelled {
                    results = items
                    isSearching = false
                }
            } catch {
                if !Task.isCancelled {
                    errorMessage = error.localizedDescription
                    isSearching = false
                }
            }
        }
    }
}
