import Foundation

final class TorrentioClient: Sendable {
    private let httpClient: HTTPClient
    private let realDebridApiKey: String
    private let baseURL: String

    init(realDebridApiKey: String, baseURL: String = "https://torrentio.strem.fun", httpClient: HTTPClient = HTTPClient()) {
        self.realDebridApiKey = realDebridApiKey
        self.baseURL = baseURL
        self.httpClient = httpClient
    }

    func streams(imdbId: String, type: MediaType) async throws -> [StreamOption] {
        let typeString = type == .movie ? "movie" : "series"
        let urlString = "\(baseURL)/realdebrid=\(realDebridApiKey)/stream/\(typeString)/\(imdbId).json"
        guard let url = URL(string: urlString) else {
            throw HTTPError.invalidURL
        }
        let response: TorrentioResponse = try await httpClient.get(url: url)
        return (response.streams ?? []).compactMap { $0.toStreamOption() }
    }

    func streams(imdbId: String, season: Int, episode: Int) async throws -> [StreamOption] {
        let urlString = "\(baseURL)/realdebrid=\(realDebridApiKey)/stream/series/\(imdbId):\(season):\(episode).json"
        guard let url = URL(string: urlString) else {
            throw HTTPError.invalidURL
        }
        let response: TorrentioResponse = try await httpClient.get(url: url)
        return (response.streams ?? []).compactMap { $0.toStreamOption() }
    }
}
