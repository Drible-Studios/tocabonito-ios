import Foundation

final class DebridStreamRepository: StreamRepository, Sendable {
    private let torrentioClient: TorrentioClient
    private let realDebridClient: RealDebridClient

    init(torrentioClient: TorrentioClient, realDebridClient: RealDebridClient) {
        self.torrentioClient = torrentioClient
        self.realDebridClient = realDebridClient
    }

    func availableStreams(imdbId: String, type: MediaType, season: Int?, episode: Int?) async throws -> [StreamOption] {
        if let season, let episode {
            return try await torrentioClient.streams(imdbId: imdbId, season: season, episode: episode)
        } else {
            return try await torrentioClient.streams(imdbId: imdbId, type: type)
        }
    }

    func resolveStream(option: StreamOption) async throws -> StreamLink {
        try await realDebridClient.resolveStream(infoHash: option.infoHash, fileIndex: option.fileIndex)
    }
}
