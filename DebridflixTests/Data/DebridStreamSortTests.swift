import Testing
@testable import Debridflix

@Suite("Stream Sort Boost")
struct DebridStreamSortTests {

    private func makeStream(title: String, quality: String, seeders: Int, languages: [String]) -> StreamOption {
        StreamOption(
            title: title,
            quality: quality,
            size: "5 GB",
            seeders: seeders,
            metadata: StreamMetadata(codec: "H265", hdr: nil, source: "WEB-DL", languages: languages, subtitles: []),
            infoHash: String(title.prefix(40).padding(toLength: 40, withPad: "0", startingAt: 0)),
            fileIndex: 0
        )
    }

    @Test func ptStreamBoostedAboveEnglishOnlyAtSameQuality() {
        let enOnly = makeStream(title: "Movie.2025.1080p.ENG", quality: "1080p", seeders: 500, languages: ["EN"])
        let ptDual = makeStream(title: "Movie.2025.1080p.DUAL", quality: "1080p", seeders: 100, languages: ["DUAL", "PT", "EN"])
        let streams = [enOnly, ptDual]

        let sorted = StreamSorter.sort(streams)

        #expect(sorted[0].title == ptDual.title)
        #expect(sorted[1].title == enOnly.title)
    }

    @Test func higherQualityStillWinsOverPtBoost() {
        let en4k = makeStream(title: "Movie.2025.4K.ENG", quality: "4K", seeders: 200, languages: ["EN"])
        let pt1080 = makeStream(title: "Movie.2025.1080p.DUAL", quality: "1080p", seeders: 300, languages: ["DUAL", "PT"])

        let sorted = StreamSorter.sort([pt1080, en4k])

        #expect(sorted[0].title == en4k.title)
    }

    @Test func multiStreamBoostedLikePortuguese() {
        let enOnly = makeStream(title: "Movie.2025.1080p.ENG", quality: "1080p", seeders: 500, languages: ["EN"])
        let multi = makeStream(title: "Movie.2025.1080p.MULTi", quality: "1080p", seeders: 80, languages: ["MULTI", "EN"])

        let sorted = StreamSorter.sort([enOnly, multi])

        #expect(sorted[0].title == multi.title)
    }
}
