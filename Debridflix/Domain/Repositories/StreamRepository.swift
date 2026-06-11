import Foundation

protocol StreamRepository: Sendable {
    func availableStreams(imdbId: String, type: MediaType, season: Int?, episode: Int?) async throws -> [StreamOption]
    func resolveStream(option: StreamOption) async throws -> StreamLink
}
