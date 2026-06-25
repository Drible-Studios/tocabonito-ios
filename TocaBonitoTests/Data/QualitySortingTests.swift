import Testing
@testable import TocaBonito

@Suite("Quality Sorting")
struct QualitySortingTests {

    @Test func qualityGroup_4K_isHighestPriority() {
        let stream = makeTorrentioStream(quality: "4K")
        #expect(stream.qualityGroup == 0)
    }

    @Test func qualityGroup_1080p_isSecond() {
        let stream = makeTorrentioStream(quality: "1080p")
        #expect(stream.qualityGroup == 1)
    }

    @Test func qualityGroup_720p_isThird() {
        let stream = makeTorrentioStream(quality: "720p")
        #expect(stream.qualityGroup == 2)
    }

    @Test func qualityGroup_480p_isFourth() {
        let stream = makeTorrentioStream(quality: "480p")
        #expect(stream.qualityGroup == 3)
    }

    @Test func qualityGroup_unknown_isLowest() {
        let stream = makeTorrentioStream(quality: "Unknown")
        #expect(stream.qualityGroup == 4)
    }

    @Test func qualityGroup_4K_beforeAll() {
        let stream4K = makeTorrentioStream(quality: "4K")
        let stream1080 = makeTorrentioStream(quality: "1080p")
        let stream720 = makeTorrentioStream(quality: "720p")
        #expect(stream4K.qualityGroup < stream1080.qualityGroup)
        #expect(stream4K.qualityGroup < stream720.qualityGroup)
    }

    @Test func availableQualities_orderedCorrectly() {
        let qualities = Set(["1080p", "4K", "720p"])
        let order = ["4K", "1080p", "720p", "480p", "Unknown"]
        let result = order.filter { qualities.contains($0) }
        #expect(result == ["4K", "1080p", "720p"])
    }

    @Test func streamOption_playabilityTier_h264Preferred() {
        let h264 = StreamOption(
            title: "Movie.x264", quality: "1080p", size: "2 GB",
            metadata: StreamMetadata(codec: "H264", hdr: nil, source: nil, languages: [], subtitles: []),
            infoHash: "a" * 40, fileIndex: 0
        )
        let h265 = StreamOption(
            title: "Movie.x265", quality: "1080p", size: "2 GB",
            metadata: StreamMetadata(codec: "H265", hdr: nil, source: nil, languages: [], subtitles: []),
            infoHash: "b" * 40, fileIndex: 0
        )
        #expect(h264.playabilityTier(fileExtension: "mkv") < h265.playabilityTier(fileExtension: "mkv"))
    }

    // MARK: - Helpers

    private func makeTorrentioStream(quality: String) -> TorrentioStream {
        let titleText: String
        switch quality {
        case "4K": titleText = "Movie.2026.2160p.WEB-DL"
        case "1080p": titleText = "Movie.2026.1080p.WEB-DL"
        case "720p": titleText = "Movie.2026.720p.WEB-DL"
        case "480p": titleText = "Movie.2026.480p.WEB-DL"
        default: titleText = "Movie.2026.WEB-DL"
        }
        return TorrentioStream(
            name: nil,
            title: titleText,
            infoHash: String(repeating: "a", count: 40),
            fileIdx: 0,
            url: nil,
            behaviorHints: nil
        )
    }
}

private extension String {
    static func * (lhs: String, rhs: Int) -> String {
        String(repeating: lhs, count: rhs)
    }
}
