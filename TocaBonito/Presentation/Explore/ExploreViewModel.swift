import SwiftUI
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "Explore")

@Observable @MainActor
final class ExploreViewModel {
    private let catalogRepository: any CatalogRepository

    var selectedType: MediaType = .movie
    var genres: [Genre] = []
    var selectedGenreIds: Set<Int> = []
    var selectedYearFilter: YearFilter?
    var genreRows: [Int: [MediaItem]] = [:]
    var isLoadingGenres = true
    var showingFilter = false
    var errorMessage: String?
    var filterVersion = 0

    init(catalogRepository: any CatalogRepository) {
        self.catalogRepository = catalogRepository
    }

    var visibleGenres: [Genre] {
        if selectedGenreIds.isEmpty {
            return genres
        }
        return genres.filter { selectedGenreIds.contains($0.id) }
    }

    func loadGenres() async {
        isLoadingGenres = true
        errorMessage = nil
        do {
            genres = try await catalogRepository.genres(type: selectedType)
            genreRows = [:]
            logger.info("🧭 Loaded \(self.genres.count) genres for \(self.selectedType.rawValue)")
        } catch {
            errorMessage = error.localizedDescription
            logger.error("🧭 Failed to load genres: \(error)")
        }
        isLoadingGenres = false
    }

    func loadRowIfNeeded(genre: Genre) async {
        guard genreRows[genre.id] == nil else { return }
        do {
            let items = try await catalogRepository.discover(
                genreId: genre.id,
                type: selectedType,
                yearFilter: selectedYearFilter,
                page: 1
            )
            genreRows[genre.id] = items
            logger.info("🧭 Loaded \(items.count) items for genre '\(genre.name)'")
        } catch {
            logger.error("🧭 Failed to load genre '\(genre.name)': \(error)")
            genreRows[genre.id] = []
        }
    }

    func onTypeChanged() async {
        genreRows = [:]
        await loadGenres()
    }

    func onFiltersChanged() {
        genreRows = [:]
        filterVersion += 1
    }

    func toggleGenre(_ id: Int) {
        if selectedGenreIds.contains(id) {
            selectedGenreIds.remove(id)
        } else {
            selectedGenreIds.insert(id)
        }
        onFiltersChanged()
    }

    func selectYear(_ filter: YearFilter?) {
        if selectedYearFilter == filter {
            selectedYearFilter = nil
        } else {
            selectedYearFilter = filter
        }
        onFiltersChanged()
    }

    func clearFilters() {
        selectedGenreIds = []
        selectedYearFilter = nil
        onFiltersChanged()
    }

    var hasActiveFilters: Bool {
        !selectedGenreIds.isEmpty || selectedYearFilter != nil
    }
}
