import Foundation

final class TMDBCatalogRepository: CatalogRepository, Sendable {
    private let client: TMDBClient

    init(client: TMDBClient) {
        self.client = client
    }

    func trending() async throws -> [MediaItem] {
        try await client.trending()
    }

    func popular(type: MediaType) async throws -> [MediaItem] {
        switch type {
        case .movie:
            return try await client.popularMovies()
        case .series:
            return try await client.popularSeries()
        }
    }

    func topRated(type: MediaType) async throws -> [MediaItem] {
        switch type {
        case .movie:
            return try await client.topRatedMovies()
        case .series:
            return try await client.topRatedSeries()
        }
    }

    func search(query: String) async throws -> [MediaItem] {
        try await client.searchMulti(query: query)
    }

    func details(id: String, type: MediaType) async throws -> MediaItem {
        switch type {
        case .movie:
            return try await client.movieDetails(id: id)
        case .series:
            return try await client.seriesDetails(id: id)
        }
    }

    func seasons(seriesId: String) async throws -> [[Episode]] {
        let seasonCount = try await client.seasonCount(seriesId: seriesId)
        var seasons: [[Episode]] = []
        for seasonNumber in 1...seasonCount {
            let episodes = try await client.season(seriesId: seriesId, seasonNumber: seasonNumber)
            seasons.append(episodes)
        }
        return seasons
    }

    func genres(type: MediaType) async throws -> [Genre] {
        switch type {
        case .movie:
            return try await client.genresForMovies()
        case .series:
            return try await client.genresForSeries()
        }
    }

    func discover(genreId: Int, type: MediaType, yearFilter: YearFilter?, page: Int) async throws -> [MediaItem] {
        switch type {
        case .movie:
            return try await client.discoverMovies(genreId: genreId, yearFilter: yearFilter, page: page)
        case .series:
            return try await client.discoverSeries(genreId: genreId, yearFilter: yearFilter, page: page)
        }
    }
}
