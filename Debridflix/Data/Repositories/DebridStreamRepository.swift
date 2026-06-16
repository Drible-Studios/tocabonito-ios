import Foundation
import os

private let logger = Logger(subsystem: "com.debridflix", category: "StreamRepo")

final class DebridStreamRepository: StreamRepository, Sendable {
    private let torrentioClient: TorrentioClient
    private let realDebridClient: RealDebridClient
    private let httpClient: HTTPClient

    init(torrentioClient: TorrentioClient, realDebridClient: RealDebridClient, httpClient: HTTPClient = HTTPClient()) {
        self.torrentioClient = torrentioClient
        self.realDebridClient = realDebridClient
        self.httpClient = httpClient
    }

    func availableStreams(imdbId: String, type: MediaType, season: Int?, episode: Int?) async throws -> [StreamOption] {
        logger.info("📦 availableStreams: imdbId=\(imdbId) type=\(type.rawValue) s=\(season ?? -1) e=\(episode ?? -1)")

        let allStreams: [StreamOption]
        if let season, let episode {
            allStreams = try await torrentioClient.streams(imdbId: imdbId, season: season, episode: episode)
        } else {
            allStreams = try await torrentioClient.streams(imdbId: imdbId, type: type)
        }

        guard !allStreams.isEmpty else { return [] }

        let sorted = allStreams.sorted { a, b in
            let aQuality = qualityOrder(a.quality)
            let bQuality = qualityOrder(b.quality)
            if aQuality != bQuality { return aQuality < bQuality }
            let aTier = a.playabilityTier(fileExtension: "mkv")
            let bTier = b.playabilityTier(fileExtension: "mkv")
            if aTier != bTier { return aTier < bTier }
            return a.seeders > b.seeders
        }

        logger.info("📦 returning \(sorted.count) streams sorted by tier")
        return sorted
    }

    func resolveStream(option: StreamOption) async throws -> StreamLink {
        logger.info("📦 resolveStream: hash=\(option.infoHash.prefix(12))... fileIndex=\(option.fileIndex) title=\(option.title)")

        // Primary path: use Torrentio's server-side resolver (same as Stremio)
        if let resolverURL = option.resolverURL {
            do {
                let link = try await resolveViaTorrentio(resolverURL: resolverURL)
                logger.info("📦 resolveStream OK (via Torrentio resolver): \(link.fileName)")
                return link
            } catch {
                logger.warning("📦 Torrentio resolver failed: \(error). Falling back to client-side RD.")
            }
        }

        // Fallback: client-side RD resolution (original flow)
        do {
            let link = try await realDebridClient.resolveStream(infoHash: option.infoHash, fileIndex: option.fileIndex)
            logger.info("📦 resolveStream OK (via RD client): \(link.fileName) hls=\(link.hlsURL?.absoluteString ?? "nil")")
            return link
        } catch {
            logger.error("📦 resolveStream FAILED: \(error)")
            throw error
        }
    }

    private func qualityOrder(_ quality: String) -> Int {
        switch quality {
        case "4K": return 0
        case "1080p": return 1
        case "720p": return 2
        case "480p": return 3
        default: return 4
        }
    }

    private func resolveViaTorrentio(resolverURL: URL) async throws -> StreamLink {
        logger.info("📦 resolveViaTorrentio: \(resolverURL.absoluteString)")
        let downloadURL = try await httpClient.resolveRedirect(url: resolverURL)
        let fileName = downloadURL.lastPathComponent

        if downloadURL.host?.contains("real-debrid.com") == false {
            logger.warning("📦 Resolver redirected to non-RD host (DMCA?): \(downloadURL.absoluteString)")
            throw HTTPError.unavailable
        }

        logger.info("📦 Resolved: \(fileName) → \(downloadURL.absoluteString)")
        return StreamLink(
            id: fileName,
            fileName: fileName,
            fileSize: 0,
            hlsURL: nil,
            directURL: downloadURL,
            quality: .full
        )
    }
}
