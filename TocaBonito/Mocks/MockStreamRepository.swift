import Foundation

final class MockStreamRepository: StreamRepository, @unchecked Sendable {
    enum ResolveMode: Sendable {
        case success
        case failure(Error)
        case delay(TimeInterval)
    }

    var resolveMode: ResolveMode = .success
    var resolveCallCount = 0

    func availableStreams(imdbId: String, type: MediaType, season: Int?, episode: Int?) async throws -> [StreamOption] {
        [
            StreamOption(
                title: "Mock.1080p.BluRay.x264",
                quality: "1080p",
                size: "2.5 GB",
                infoHash: "abc123def456",
                fileIndex: 0
            ),
            StreamOption(
                title: "Mock.720p.WEB-DL.x264",
                quality: "720p",
                size: "1.2 GB",
                infoHash: "789ghi012jkl",
                fileIndex: 0
            ),
            StreamOption(
                title: "Mock.4K.HDR.HEVC",
                quality: "4K",
                size: "8.1 GB",
                infoHash: "mno345pqr678",
                fileIndex: 0
            ),
        ]
    }

    func resolveStream(option: StreamOption) async throws -> StreamLink {
        resolveCallCount += 1
        switch resolveMode {
        case .success:
            return StreamLink(
                id: "mock-stream-\(option.id)",
                fileName: "mock_video.mp4",
                fileSize: 2_500_000_000,
                hlsURL: nil,
                directURL: URL(string: "https://example.com/download/mock_video.mp4")!,
                quality: .full
            )
        case .failure(let error):
            throw error
        case .delay(let interval):
            try await Task.sleep(for: .seconds(interval))
            return StreamLink(
                id: "mock-stream-\(option.id)",
                fileName: "mock_video.mp4",
                fileSize: 2_500_000_000,
                hlsURL: nil,
                directURL: URL(string: "https://example.com/download/mock_video.mp4")!,
                quality: .full
            )
        }
    }
}
