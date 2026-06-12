import Foundation
import os

private let logger = Logger(subsystem: "com.debridflix", category: "StreamRepo")

final class DebridStreamRepository: StreamRepository, Sendable {
    private let torrentioClient: TorrentioClient
    private let realDebridClient: RealDebridClient

    init(torrentioClient: TorrentioClient, realDebridClient: RealDebridClient) {
        self.torrentioClient = torrentioClient
        self.realDebridClient = realDebridClient
    }

    func availableStreams(imdbId: String, type: MediaType, season: Int?, episode: Int?) async throws -> [StreamOption] {
        logger.info("📦 availableStreams: imdbId=\(imdbId) type=\(type.rawValue) s=\(season ?? -1) e=\(episode ?? -1)")
        if let season, let episode {
            return try await torrentioClient.streams(imdbId: imdbId, season: season, episode: episode)
        } else {
            return try await torrentioClient.streams(imdbId: imdbId, type: type)
        }
    }

    func resolveStream(option: StreamOption) async throws -> StreamLink {
        logger.info("📦 resolveStream: hash=\(option.infoHash.prefix(12))... fileIndex=\(option.fileIndex) title=\(option.title)")
        do {
            let link = try await realDebridClient.resolveStream(infoHash: option.infoHash, fileIndex: option.fileIndex)
            logger.info("📦 resolveStream OK: \(link.fileName) hls=\(link.hlsURL?.absoluteString ?? "nil")")
            return link
        } catch {
            logger.error("📦 resolveStream FAILED: \(error)")
            throw error
        }
    }
}
