import Foundation

final class TMDBClient: Sendable {
    private let httpClient: HTTPClient
    private let apiKey: String
    private let baseURL = "https://api.themoviedb.org/3"

    init(apiKey: String, httpClient: HTTPClient = HTTPClient()) {
        self.apiKey = apiKey
        self.httpClient = httpClient
    }

    private var authHeaders: [String: String] {
        ["Authorization": "Bearer \(apiKey)"]
    }

    func trending() async throws -> [MediaItem] {
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/trending/all/week"),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem() }
    }

    func popularMovies() async throws -> [MediaItem] {
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/movie/popular"),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem(forcedType: .movie) }
    }

    func popularSeries() async throws -> [MediaItem] {
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/tv/popular"),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem(forcedType: .series) }
    }

    func topRatedMovies() async throws -> [MediaItem] {
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/movie/top_rated"),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem(forcedType: .movie) }
    }

    func topRatedSeries() async throws -> [MediaItem] {
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/tv/top_rated"),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem(forcedType: .series) }
    }

    func searchMulti(query: String) async throws -> [MediaItem] {
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/search/multi", queryItems: [
                URLQueryItem(name: "query", value: query)
            ]),
            headers: authHeaders
        )
        return response.results
            .filter { $0.mediaType == "movie" || $0.mediaType == "tv" }
            .map { $0.toMediaItem() }
    }

    func movieDetails(id: String) async throws -> MediaItem {
        let response: TMDBMovieDetails = try await httpClient.get(
            url: makeURL(path: "/movie/\(id)", queryItems: [
                URLQueryItem(name: "append_to_response", value: "external_ids")
            ]),
            headers: authHeaders
        )
        return response.toMediaItem()
    }

    func seriesDetails(id: String) async throws -> MediaItem {
        let response: TMDBSeriesDetails = try await httpClient.get(
            url: makeURL(path: "/tv/\(id)", queryItems: [
                URLQueryItem(name: "append_to_response", value: "external_ids")
            ]),
            headers: authHeaders
        )
        return response.toMediaItem()
    }

    func seasonCount(seriesId: String) async throws -> Int {
        let response: TMDBSeriesDetails = try await httpClient.get(
            url: makeURL(path: "/tv/\(seriesId)", queryItems: [
                URLQueryItem(name: "append_to_response", value: "external_ids")
            ]),
            headers: authHeaders
        )
        return response.numberOfSeasons ?? 1
    }

    func season(seriesId: String, seasonNumber: Int) async throws -> [Episode] {
        let response: TMDBSeasonResponse = try await httpClient.get(
            url: makeURL(path: "/tv/\(seriesId)/season/\(seasonNumber)"),
            headers: authHeaders
        )
        return response.episodes.map { $0.toEpisode() }
    }

    func genresForMovies() async throws -> [Genre] {
        let response: TMDBGenreListResponse = try await httpClient.get(
            url: makeURL(path: "/genre/movie/list"),
            headers: authHeaders
        )
        return response.genres.map { $0.toGenre() }
    }

    func genresForSeries() async throws -> [Genre] {
        let response: TMDBGenreListResponse = try await httpClient.get(
            url: makeURL(path: "/genre/tv/list"),
            headers: authHeaders
        )
        return response.genres.map { $0.toGenre() }
    }

    func discoverMovies(genreId: Int, yearFilter: YearFilter?, page: Int = 1) async throws -> [MediaItem] {
        var queryItems = [
            URLQueryItem(name: "with_genres", value: "\(genreId)"),
            URLQueryItem(name: "sort_by", value: "popularity.desc"),
            URLQueryItem(name: "page", value: "\(page)"),
        ]
        if let yearFilter {
            queryItems.append(contentsOf: yearFilter.movieQueryItems)
        }
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/discover/movie", queryItems: queryItems),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem(forcedType: .movie) }
    }

    func discoverSeries(genreId: Int, yearFilter: YearFilter?, page: Int = 1) async throws -> [MediaItem] {
        var queryItems = [
            URLQueryItem(name: "with_genres", value: "\(genreId)"),
            URLQueryItem(name: "sort_by", value: "popularity.desc"),
            URLQueryItem(name: "page", value: "\(page)"),
        ]
        if let yearFilter {
            queryItems.append(contentsOf: yearFilter.seriesQueryItems)
        }
        let response: TMDBPagedResponse<TMDBMediaResult> = try await httpClient.get(
            url: makeURL(path: "/discover/tv", queryItems: queryItems),
            headers: authHeaders
        )
        return response.results.map { $0.toMediaItem(forcedType: .series) }
    }

    private func makeURL(path: String, queryItems: [URLQueryItem] = []) -> URL {
        var components = URLComponents(string: "\(baseURL)\(path)")!
        components.queryItems = queryItems.isEmpty ? nil : queryItems
        return components.url!
    }
}
