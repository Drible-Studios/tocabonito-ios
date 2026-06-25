import Foundation
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "OpenSubtitles")

final class OpenSubtitlesClient: Sendable {
    private let apiKey: String
    private let httpClient: HTTPClient
    private let baseURL = "https://api.opensubtitles.com/api/v1"

    init(apiKey: String, httpClient: HTTPClient) {
        self.apiKey = apiKey
        self.httpClient = httpClient
    }

    var isConfigured: Bool { !apiKey.isEmpty }

    private var headers: [String: String] {
        [
            "Api-Key": apiKey,
            "User-Agent": "TocaBonito v1.0",
            "Content-Type": "application/json"
        ]
    }

    private func authHeaders(token: String) -> [String: String] {
        var h = headers
        h["Authorization"] = "Bearer \(token)"
        return h
    }

    func searchURL(imdbId: String, season: Int?, episode: Int?, languages: [String]) -> URL {
        let numericId = imdbId.replacingOccurrences(of: "tt", with: "")
        var components = URLComponents(string: "\(baseURL)/subtitles")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "imdb_id", value: numericId),
            URLQueryItem(name: "languages", value: languages.joined(separator: ",")),
            URLQueryItem(name: "order_by", value: "download_count"),
            URLQueryItem(name: "order_direction", value: "desc")
        ]
        if let season {
            items.append(URLQueryItem(name: "season_number", value: "\(season)"))
        }
        if let episode {
            items.append(URLQueryItem(name: "episode_number", value: "\(episode)"))
        }
        components.queryItems = items
        return components.url!
    }

    func search(imdbId: String, season: Int? = nil, episode: Int? = nil, languages: [String]) async throws -> [OSSubtitleResult] {
        let url = searchURL(imdbId: imdbId, season: season, episode: episode, languages: languages)
        logger.info("Searching subtitles: \(url.absoluteString)")
        let response: OSSearchResponse = try await httpClient.get(url: url, headers: headers)
        logger.info("Found \(response.totalCount) subtitles")
        return response.data
    }

    func login(username: String, password: String) async throws -> String {
        let url = URL(string: "\(baseURL)/login")!
        struct LoginBody: Encodable, Sendable { let username: String; let password: String }
        let response: OSLoginResponse = try await httpClient.post(
            url: url,
            body: LoginBody(username: username, password: password),
            headers: headers
        )
        logger.info("Login successful, token obtained")
        return response.token
    }

    func download(fileId: Int, token: String) async throws -> URL {
        let url = URL(string: "\(baseURL)/download")!
        struct DownloadBody: Encodable, Sendable { let fileId: Int }
        let response: OSDownloadResponse = try await httpClient.post(
            url: url,
            body: DownloadBody(fileId: fileId),
            headers: authHeaders(token: token)
        )
        logger.info("Download link obtained, \(response.remaining) remaining today")
        guard let downloadURL = URL(string: response.link) else {
            throw OpenSubtitlesError.invalidDownloadLink
        }
        return downloadURL
    }
}

enum OpenSubtitlesError: Error {
    case invalidDownloadLink
    case notConfigured
    case loginRequired
}
