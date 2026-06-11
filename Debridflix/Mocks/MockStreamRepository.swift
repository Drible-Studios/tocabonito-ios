import Foundation

final class MockStreamRepository: StreamRepository, Sendable {
    func availableStreams(imdbId: String, type: MediaType, season: Int?, episode: Int?) async throws -> [StreamOption] {
        try await Task.sleep(for: .milliseconds(500))
        return [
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
        try await Task.sleep(for: .milliseconds(500))
        return StreamLink(
            id: "mock-stream-\(option.id)",
            fileName: "mock_video.mp4",
            fileSize: 2_500_000_000,
            hlsURL: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/adv_dv_atmos/main.m3u8"),
            directURL: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/adv_dv_atmos/main.m3u8")!,
            quality: .full
        )
    }
}
