import Testing
@testable import TocaBonito

@Suite("Filter Logic")
struct FilterLogicTests {

    private func makeStream(
        quality: String = "1080p",
        source: String? = nil,
        codec: String? = nil,
        languages: [String] = [],
        subtitles: [String] = []
    ) -> StreamOption {
        StreamOption(
            title: "Movie.\(quality)",
            quality: quality,
            size: "2 GB",
            seeders: 50,
            metadata: StreamMetadata(
                codec: codec,
                hdr: nil,
                source: source,
                languages: languages,
                subtitles: subtitles
            ),
            infoHash: String(repeating: "a", count: 40),
            fileIndex: 0
        )
    }

    @Test func filteredStreams_noFilters_returnsAll() {
        let streams = [
            makeStream(quality: "4K"),
            makeStream(quality: "1080p"),
            makeStream(quality: "720p"),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: nil, codec: nil, language: nil)
        #expect(filtered.count == 3)
    }

    @Test func filteredStreams_qualityFilter_filtersCorrectly() {
        let streams = [
            makeStream(quality: "4K"),
            makeStream(quality: "1080p"),
            makeStream(quality: "1080p"),
            makeStream(quality: "720p"),
        ]
        let filtered = applyFilters(streams: streams, quality: "1080p", source: nil, codec: nil, language: nil)
        #expect(filtered.count == 2)
        #expect(filtered.allSatisfy { $0.quality == "1080p" })
    }

    @Test func filteredStreams_sourceFilter_filtersCorrectly() {
        let streams = [
            makeStream(source: "WEB-DL"),
            makeStream(source: "BluRay"),
            makeStream(source: "WEB-DL"),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: "BluRay", codec: nil, language: nil)
        #expect(filtered.count == 1)
        #expect(filtered.first?.metadata.source == "BluRay")
    }

    @Test func filteredStreams_codecFilter_filtersCorrectly() {
        let streams = [
            makeStream(codec: "H264"),
            makeStream(codec: "H265"),
            makeStream(codec: "H264"),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: nil, codec: "H264", language: nil)
        #expect(filtered.count == 2)
        #expect(filtered.allSatisfy { $0.metadata.codec == "H264" })
    }

    @Test func filteredStreams_languageFilter_filtersCorrectly() {
        let streams = [
            makeStream(languages: ["EN", "IT"]),
            makeStream(languages: ["EN"]),
            makeStream(languages: ["FR"]),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: nil, codec: nil, language: "IT")
        #expect(filtered.count == 1)
        #expect(filtered.first?.metadata.languages.contains("IT") == true)
    }

    @Test func filteredStreams_multipleFilters_combinedCorrectly() {
        let streams = [
            makeStream(quality: "1080p", source: "WEB-DL", codec: "H264", languages: ["EN"]),
            makeStream(quality: "1080p", source: "BluRay", codec: "H264", languages: ["EN"]),
            makeStream(quality: "4K", source: "WEB-DL", codec: "H265", languages: ["EN"]),
            makeStream(quality: "1080p", source: "WEB-DL", codec: "H265", languages: ["FR"]),
        ]
        let filtered = applyFilters(streams: streams, quality: "1080p", source: "WEB-DL", codec: nil, language: nil)
        #expect(filtered.count == 2)
    }

    @Test func availableSources_orderedCorrectly() {
        let sources = Set(["WEBRip", "BluRay", "WEB-DL"])
        let order = ["BluRay", "WEB-DL", "WEBRip", "TS", "CAM"]
        let result = order.filter { sources.contains($0) }
        #expect(result == ["BluRay", "WEB-DL", "WEBRip"])
    }

    @Test func availableCodecs_orderedCorrectly() {
        let codecs = Set(["H265", "H264", "AV1"])
        let order = ["H264", "H265", "AV1"]
        let result = order.filter { codecs.contains($0) }
        #expect(result == ["H264", "H265", "AV1"])
    }

    @Test func filteredStreams_subtitleFilter_filtersCorrectly() {
        let streams = [
            makeStream(subtitles: ["EN", "PT"]),
            makeStream(subtitles: ["EN"]),
            makeStream(subtitles: ["FR"]),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: nil, codec: nil, language: nil, subtitle: "PT")
        #expect(filtered.count == 1)
        #expect(filtered.first?.metadata.subtitles.contains("PT") == true)
    }

    @Test func filteredStreams_subtitleFilter_passesStreamsWithNoSubtitleInfo() {
        let streams = [
            makeStream(subtitles: ["EN", "PT"]),
            makeStream(subtitles: []),
            makeStream(subtitles: ["FR"]),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: nil, codec: nil, language: nil, subtitle: "PT")
        #expect(filtered.count == 2)
    }

    @Test func filteredStreams_subtitleFilter_nil_returnsAll() {
        let streams = [
            makeStream(subtitles: ["EN"]),
            makeStream(subtitles: []),
            makeStream(subtitles: ["FR"]),
        ]
        let filtered = applyFilters(streams: streams, quality: nil, source: nil, codec: nil, language: nil, subtitle: nil)
        #expect(filtered.count == 3)
    }

    // MARK: - Helpers

    private func applyFilters(
        streams: [StreamOption],
        quality: String?,
        source: String?,
        codec: String?,
        language: String?,
        subtitle: String? = nil
    ) -> [StreamOption] {
        var result = streams
        if let q = quality {
            result = result.filter { $0.quality == q }
        }
        if let s = source {
            result = result.filter { $0.metadata.source == s }
        }
        if let c = codec {
            result = result.filter { $0.metadata.codec == c }
        }
        if let l = language {
            result = result.filter { $0.metadata.languages.contains(l) }
        }
        if let sub = subtitle {
            result = result.filter { $0.metadata.subtitles.isEmpty || $0.metadata.subtitles.contains(sub) }
        }
        return result
    }
}
