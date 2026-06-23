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

    @Test func parsesDubladoAsPortuguese() {
        let title = "Avatar.Fire.And.Ash.2025.1080p.WEBRip.Dublado.mkv\n👤 67 💾 5.86 GB ⚙️ Comando\n🇬🇧 / 🇵🇹"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("PT"))
    }

    @Test func parsesNacionalAsPortuguese() {
        let title = "Deadpool.2024.1080p.WEB-DL.Nacional.x264\n👤 50 💾 3.2 GB ⚙️ Comando"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("PT"))
    }

    @Test func parsesPtBrPattern() {
        let title = "Deadpool.e.Wolverine.720p.MP4.WEB-DL.Dublado.pt_BR\n👤 30 💾 2.1 GB ⚙️ BluDV"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("PT"))
    }

    @Test func parsesMultiAudioTag() {
        let title = "Avatar.Fire.And.Ash.2025.2160p.WEB-DL.MULTi.DDP5.1.Atmos.H265-BTM\n👤 86 💾 43.62 GB ⚙️ ThePirateBay\nMulti Audio"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("MULTI"))
    }

    @Test func parsesDualWithoutPtDoesNotAddPt() {
        let title = "Deadpool.2024.DUAL-AUDiO.SPA-ENG.1080p.HDTS.H.264-DMnT\n👤 8 💾 9.31 GB ⚙️ TorrentGalaxy\nDual Audio / 🇬🇧 / 🇪🇸"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("DUAL"))
        #expect(metadata.languages.contains("EN"))
        #expect(metadata.languages.contains("ES"))
        #expect(!metadata.languages.contains("PT"))
    }

    // MARK: - Server-Side Annotation Parsing

    @Test func parsesServerSideAnnotationWithPortugueseFlag() {
        let title = "Avatar.Fogo.e.Cinzas.2025.WEB-DL.2160p.HDR.x265.DUAL.7.1-SF\n👤 318 💾 35.48 GB ⚙️ Comando\nDual Audio / 🇬🇧 / 🇵🇹"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("PT"))
        #expect(metadata.languages.contains("EN"))
        #expect(metadata.languages.contains("DUAL"))
    }

    @Test func parsesMultiAudioAnnotationWithFrenchFlag() {
        let title = "Avatar.Fire.and.Ash.2025.MULTi.FRENCH.HDR.DV.2160p.WEB.H265-SUPPLY\n👤 27 💾 35.48 GB ⚙️ ThePirateBay\nMulti Audio / 🇫🇷"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("MULTI"))
        #expect(metadata.languages.contains("FR"))
    }

    @Test func parsesDualAnnotationWithoutFlagsDetectsOnlyDual() {
        let title = "Avatar.Fire.and.Ash.2025.2160p.WEBSCREENER.H.265.Dual.YG\n👤 499 💾 20.15 GB ⚙️ ThePirateBay\nDual Audio"
        let metadata = StreamMetadataParser.parse(title: title)
        #expect(metadata.languages.contains("DUAL"))
        #expect(!metadata.languages.contains("PT"))
    }
}
