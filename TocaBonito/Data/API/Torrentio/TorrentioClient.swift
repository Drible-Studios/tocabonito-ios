import Foundation
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "Torrentio")

final class TorrentioClient: Sendable {
    private let httpClient: HTTPClient
    private let configPath: String
    private let baseURL: String

    init(realDebridApiKey: String, baseURL: String = "https://torrentio.strem.fun", httpClient: HTTPClient = HTTPClient()) {
        self.configPath = "providers=yts,eztv,rarbg,1337x,thepiratebay,kickasstorrents,torrentgalaxy,magnetdl,horriblesubs,nyaasi,tokyotosho,anidex,nekobt,rutor,comando,bludv,micoleaodublado|language=portuguese|realdebrid=\(realDebridApiKey)"
        self.baseURL = baseURL
        self.httpClient = httpClient
    }

    func streams(imdbId: String, type: MediaType) async throws -> [StreamOption] {
        let typeString = type == .movie ? "movie" : "series"
        let urlString = "\(baseURL)/\(configPath)/stream/\(typeString)/\(imdbId).json"
        logger.info("📡 Torrentio request: \(urlString)")
        guard let url = URL(string: urlString) else {
            logger.error("📡 Torrentio: invalid URL")
            throw HTTPError.invalidURL
        }
        let (data, options) = try await fetchAndParse(url: url)
        logFirstStream(data: data)
        logger.info("📡 Torrentio: \(options.count) valid options")
        return options
    }

    func streams(imdbId: String, season: Int, episode: Int) async throws -> [StreamOption] {
        let urlString = "\(baseURL)/\(configPath)/stream/series/\(imdbId):\(season):\(episode).json"
        logger.info("📡 Torrentio request: \(urlString)")
        guard let url = URL(string: urlString) else {
            logger.error("📡 Torrentio: invalid URL")
            throw HTTPError.invalidURL
        }
        let (data, options) = try await fetchAndParse(url: url)
        logFirstStream(data: data)
        logger.info("📡 Torrentio: \(options.count) valid options")
        return options
    }

    private func fetchAndParse(url: URL) async throws -> (Data, [StreamOption]) {
        let data = try await httpClient.getRaw(url: url)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(TorrentioResponse.self, from: data)
        let streams = response.streams ?? []
        let sorted = streams.sorted { a, b in
            if a.qualityGroup != b.qualityGroup {
                return a.qualityGroup < b.qualityGroup
            }
            if a.isH264 != b.isH264 {
                return a.isH264
            }
            return a.parsedSeeders > b.parsedSeeders
        }
        let options = sorted.compactMap { $0.toStreamOption() }
        logger.info("📡 Torrentio response: \(streams.count) raw → \(options.count) valid (4K included)")
        if let first = sorted.first {
            logger.info("📡 Top stream: \(first.parsedQuality) 👤\(first.parsedSeeders) \(first.isH264 ? "h264" : "other") \(first.parsedTitle)")
        }
        if let firstWithURL = options.first(where: { $0.resolverURL != nil }) {
            logger.info("📡 First resolver URL: \(firstWithURL.resolverURL!.absoluteString)")
        }
        return (data, options)
    }

    private func logFirstStream(data: Data) {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let streams = json["streams"] as? [[String: Any]],
              let first = streams.first else { return }
        if let firstJson = try? JSONSerialization.data(withJSONObject: first, options: .prettyPrinted),
           let str = String(data: firstJson, encoding: .utf8) {
            logger.info("📡 First stream JSON: \(str)")
        }
    }
}
