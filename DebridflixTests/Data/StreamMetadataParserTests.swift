import Testing
@testable import Debridflix

@Suite("StreamMetadataParser")
struct StreamMetadataParserTests {

    // MARK: - Languages

    @Test func parsesLanguagesFromFlagEmojis() {
        let title = "Mortal Kombat II (2026) 2160p H265\n👤 95 💾 3.83 GB ⚙️ ThePirateBay\n🇬🇧 / 🇮🇹"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("EN"))
        #expect(metadata.languages.contains("IT"))
    }

    @Test func parsesLanguagesFromTextCodes() {
        let title = "Michael (2026) iTA-ENG.WEBDL.1080p.x264-Dr4gon.mkv"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("IT"))
        #expect(metadata.languages.contains("EN"))
    }

    @Test func parsesDualAudioTag() {
        let title = "Michael.2026.1080p.WEB-DL.DDP5.1.H.264.Dual.YG"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("DUAL"))
    }

    @Test func parsesSubtitlesFromTitle() {
        let title = "Michael (2026) AC3 5.1 ITA.ENG 1080p H265 sub ita.eng"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.subtitles.contains("IT"))
        #expect(metadata.subtitles.contains("EN"))
    }

    @Test func parsesRussianFlag() {
        let title = "Майкл / Michael (2026)\n👤 230 💾 22.58 GB ⚙️ Rutor\n🇬🇧 / 🇷🇺"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("EN"))
        #expect(metadata.languages.contains("RU"))
    }

    // MARK: - Video Type (Codec / HDR)

    @Test func parsesH265Codec() {
        let title = "Movie.2026.1080p.WEBRip.10Bit.DDP.5.1.x265-NeoNoir"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.codec == "H265")
    }

    @Test func parsesH264Codec() {
        let title = "Movie.2026.1080p.AMZN.WEB-DL.DDP5.1.H.264-KyoGo"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.codec == "H264")
    }

    @Test func parsesHDRType() {
        let title = "Movie (2026) UHD WEB-DL 2160p | 4K | HDR10+ | Dolby Vision"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.hdr == "DV")
    }

    @Test func parsesHDR10() {
        let title = "Movie.2026.2160p.WEB-DL.HDR.HEVC"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.hdr == "HDR")
        #expect(metadata.codec == "H265")
    }

    // MARK: - Source Type

    @Test func parsesWebDLSource() {
        let title = "Movie.2026.1080p.AMZN.WEB-DL.DDP5.1.H.264"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.source == "WEB-DL")
    }

    @Test func parsesBluRaySource() {
        let title = "Movie.2026.1080p.BluRay.REMUX.AVC.DTS-HD"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.source == "BluRay")
    }

    @Test func parsesWEBRipSource() {
        let title = "Movie 2026 1080p WEBRip"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.source == "WEBRip")
    }

    @Test func parsesCamSource() {
        let title = "Movie.2026.1080p.HDTS.h265.Dual"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.source == "TS")
    }
}
