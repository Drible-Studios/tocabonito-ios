import Testing
@testable import TocaBonito

@Suite("SubtitleCodec")
struct SubtitleCodecTests {

    // MARK: - isBitmap Detection

    @Test func detectsPGSAsBitmap() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "S_HDMV/PGS")
        #expect(track.isBitmap == true)
    }

    @Test func detectsHDMVAsBitmap() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "hdmv_pgs_subtitle")
        #expect(track.isBitmap == true)
    }

    @Test func detectsDVDSubAsBitmap() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "dvdsub")
        #expect(track.isBitmap == true)
    }

    @Test func detectsDVBAsBitmap() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "dvb_subtitle")
        #expect(track.isBitmap == true)
    }

    @Test func srtIsNotBitmap() {
        let track = SubtitleTrack(index: 1, name: "Spanish", languageCode: "es", codec: "S_TEXT/UTF8")
        #expect(track.isBitmap == false)
    }

    @Test func assIsNotBitmap() {
        let track = SubtitleTrack(index: 1, name: "Spanish", languageCode: "es", codec: "S_TEXT/ASS")
        #expect(track.isBitmap == false)
    }

    @Test func subripIsNotBitmap() {
        let track = SubtitleTrack(index: 1, name: "Portuguese", languageCode: "pt", codec: "subrip")
        #expect(track.isBitmap == false)
    }

    @Test func nilCodecIsNotBitmap() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: nil)
        #expect(track.isBitmap == false)
    }

    @Test func emptyCodecIsNotBitmap() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "")
        #expect(track.isBitmap == false)
    }

    // MARK: - displayName with Bitmap Label

    @Test func bitmapTrackShowsLabel() {
        let track = SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "S_HDMV/PGS")
        #expect(track.displayName == "English (Bitmap)")
    }

    @Test func textTrackShowsPlainName() {
        let track = SubtitleTrack(index: 2, name: "Spanish", languageCode: "es", codec: "S_TEXT/UTF8")
        #expect(track.displayName == "Spanish")
    }

    @Test func noCodecTrackShowsPlainName() {
        let track = SubtitleTrack(index: 1, name: "English [SRT]", languageCode: "en")
        #expect(track.displayName == "English [SRT]")
    }

    // MARK: - Avatar-like MKV Track Layout

    @Test func avatarMKVTypicalLayout() {
        // Simulates typical Avatar MKV: English PGS + Spanish SRT + Portuguese SRT
        let names = ["Disable", "English", "English (Forced)", "Spanish", "Portuguese"]
        let indexes = [-1, 1, 2, 3, 4]
        let codecMap: [Int: String] = [
            1: "S_HDMV/PGS",
            2: "S_HDMV/PGS",
            3: "S_TEXT/UTF8",
            4: "S_TEXT/UTF8",
        ]

        let tracks = TrackManager.parseVLCSubtitleTracks(names: names, indexes: indexes, codecMap: codecMap)

        #expect(tracks.count == 4)

        // English full subs - PGS bitmap
        #expect(tracks[0].name == "English")
        #expect(tracks[0].languageCode == "en")
        #expect(tracks[0].isBitmap == true)
        #expect(tracks[0].displayName == "English (Bitmap)")

        // English forced - PGS bitmap
        #expect(tracks[1].name == "English (Forced)")
        #expect(tracks[1].languageCode == "en")
        #expect(tracks[1].isBitmap == true)

        // Spanish - SRT text (should work!)
        #expect(tracks[2].name == "Spanish")
        #expect(tracks[2].languageCode == "es")
        #expect(tracks[2].isBitmap == false)
        #expect(tracks[2].displayName == "Spanish")

        // Portuguese - SRT text (should work!)
        #expect(tracks[3].name == "Portuguese")
        #expect(tracks[3].languageCode == "pt")
        #expect(tracks[3].isBitmap == false)
    }

    @Test func mixedCodecMKVWithForcedTrack() {
        // Some MKVs have: forced English SRT + full English PGS + other SRTs
        let names = ["Disable", "English (Forced)", "English", "French", "German"]
        let indexes = [-1, 1, 2, 3, 4]
        let codecMap: [Int: String] = [
            1: "S_TEXT/UTF8",        // Forced is SRT
            2: "S_HDMV/PGS",        // Full is PGS
            3: "S_TEXT/UTF8",
            4: "S_TEXT/UTF8",
        ]

        let tracks = TrackManager.parseVLCSubtitleTracks(names: names, indexes: indexes, codecMap: codecMap)

        // English Forced should work (SRT)
        #expect(tracks[0].isBitmap == false)
        #expect(tracks[0].displayName == "English (Forced)")

        // English Full should be marked as bitmap
        #expect(tracks[1].isBitmap == true)
        #expect(tracks[1].displayName == "English (Bitmap)")

        // Other languages work fine
        #expect(tracks[2].isBitmap == false)
        #expect(tracks[3].isBitmap == false)
    }

    // MARK: - Codec Map Missing (VLC didn't provide info)

    @Test func tracksWithoutCodecMapStillParse() {
        let names = ["Disable", "English", "Spanish"]
        let indexes = [-1, 1, 2]

        let tracks = TrackManager.parseVLCSubtitleTracks(names: names, indexes: indexes, codecMap: [:])

        #expect(tracks.count == 2)
        #expect(tracks[0].codec == nil)
        #expect(tracks[0].isBitmap == false)
        #expect(tracks[0].displayName == "English")
    }

    // MARK: - Best Subtitle Selection Prefers Text Over Bitmap

    @Test @MainActor func bestSubtitlePrefersTextOverBitmapForSameLanguage() {
        let manager = TrackManager()
        manager.preferredSubtitleLanguage = "en"
        let tracks = [
            SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "S_HDMV/PGS"),
            SubtitleTrack(index: 2, name: "English (Forced)", languageCode: "en", codec: "S_TEXT/UTF8"),
            SubtitleTrack(index: 3, name: "Spanish", languageCode: "es", codec: "S_TEXT/UTF8"),
        ]

        let best = manager.bestSubtitleTrack(from: tracks)
        // Should prefer the text-based English track over the PGS one
        #expect(best?.index == 2)
        #expect(best?.isBitmap == false)
    }

    @Test @MainActor func bestSubtitleFallsToBitmapIfOnlyOption() {
        let manager = TrackManager()
        manager.preferredSubtitleLanguage = "en"
        let tracks = [
            SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "S_HDMV/PGS"),
            SubtitleTrack(index: 2, name: "Spanish", languageCode: "es", codec: "S_TEXT/UTF8"),
        ]

        let best = manager.bestSubtitleTrack(from: tracks)
        // Only English option is PGS, still selects it as fallback
        #expect(best?.index == 1)
        #expect(best?.isBitmap == true)
    }

    @Test @MainActor func bestSubtitleReturnsNilWhenNoMatch() {
        let manager = TrackManager()
        manager.preferredSubtitleLanguage = "ja"
        let tracks = [
            SubtitleTrack(index: 1, name: "English", languageCode: "en", codec: "S_HDMV/PGS"),
            SubtitleTrack(index: 2, name: "Spanish", languageCode: "es", codec: "S_TEXT/UTF8"),
        ]

        let best = manager.bestSubtitleTrack(from: tracks)
        #expect(best == nil)
    }
}
