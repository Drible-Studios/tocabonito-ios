import Testing
@testable import Debridflix

@Suite("TrackManager")
struct TrackManagerTests {

    // MARK: - VLC Track Parsing

    @Test func parsesVLCAudioTracksFromArrays() {
        let names: [String] = ["Disable", "English", "French"]
        let indexes: [Int] = [-1, 1, 2]
        let tracks = TrackManager.parseVLCAudioTracks(names: names, indexes: indexes)
        #expect(tracks.count == 2)
        #expect(tracks[0].name == "English")
        #expect(tracks[0].index == 1)
        #expect(tracks[1].name == "French")
        #expect(tracks[1].index == 2)
    }

    @Test func parsesVLCSubtitleTracksFromArrays() {
        let names: [String] = ["Disable", "English [SRT]", "Portuguese"]
        let indexes: [Int] = [-1, 1, 2]
        let tracks = TrackManager.parseVLCSubtitleTracks(names: names, indexes: indexes)
        #expect(tracks.count == 2)
        #expect(tracks[0].name == "English [SRT]")
        #expect(tracks[0].index == 1)
        #expect(tracks[1].name == "Portuguese")
        #expect(tracks[1].index == 2)
    }

    @Test func parsesVLCAudioTracksHandlesMismatchedArrays() {
        let names: [String] = ["Disable", "English"]
        let indexes: [Int] = [-1, 1, 2]
        let tracks = TrackManager.parseVLCAudioTracks(names: names, indexes: indexes)
        #expect(tracks.count == 1)
        #expect(tracks[0].name == "English")
    }

    @Test func parsesVLCAudioTracksHandlesEmptyArrays() {
        let tracks = TrackManager.parseVLCAudioTracks(names: [], indexes: [])
        #expect(tracks.isEmpty)
    }

    // MARK: - Subtitle Delay

    @Test @MainActor func subtitleDelayDefaultsToZero() {
        let manager = TrackManager()
        #expect(manager.subtitleDelay == 0)
    }

    @Test @MainActor func subtitleDelayIncrementsBy500ms() {
        let manager = TrackManager()
        manager.incrementSubtitleDelay()
        #expect(manager.subtitleDelay == 500)
        manager.incrementSubtitleDelay()
        #expect(manager.subtitleDelay == 1000)
    }

    @Test @MainActor func subtitleDelayDecrementsBy500ms() {
        let manager = TrackManager()
        manager.decrementSubtitleDelay()
        #expect(manager.subtitleDelay == -500)
    }

    @Test @MainActor func subtitleDelayResetsToZero() {
        let manager = TrackManager()
        manager.incrementSubtitleDelay()
        manager.incrementSubtitleDelay()
        manager.resetSubtitleDelay()
        #expect(manager.subtitleDelay == 0)
    }

    @Test @MainActor func subtitleDelayClampsAtPositiveBound() {
        let manager = TrackManager()
        for _ in 0..<30 {
            manager.incrementSubtitleDelay()
        }
        #expect(manager.subtitleDelay == 10000)
    }

    @Test @MainActor func subtitleDelayClampsAtNegativeBound() {
        let manager = TrackManager()
        for _ in 0..<30 {
            manager.decrementSubtitleDelay()
        }
        #expect(manager.subtitleDelay == -10000)
    }

    // MARK: - Language Code Extraction

    @Test func extractsLanguageCodeFromTrackName() {
        #expect(TrackManager.extractLanguageCode(from: "English") == "en")
        #expect(TrackManager.extractLanguageCode(from: "French") == "fr")
        #expect(TrackManager.extractLanguageCode(from: "Portuguese") == "pt")
        #expect(TrackManager.extractLanguageCode(from: "Japanese") == "ja")
        #expect(TrackManager.extractLanguageCode(from: "Track 3") == nil)
    }

    @Test func extractsLanguageCodeFromBracketedName() {
        #expect(TrackManager.extractLanguageCode(from: "English [SRT]") == "en")
        #expect(TrackManager.extractLanguageCode(from: "French (Forced)") == "fr")
    }

    // MARK: - Preference Auto-Selection

    @Test @MainActor func bestAudioTrackMatchesPreferredLanguage() {
        let manager = TrackManager()
        manager.preferredAudioLanguage = "fr"
        let tracks = [
            AudioTrack(index: 1, name: "English", languageCode: "en"),
            AudioTrack(index: 2, name: "French", languageCode: "fr"),
            AudioTrack(index: 3, name: "Spanish", languageCode: "es"),
        ]
        let best = manager.bestAudioTrack(from: tracks)
        #expect(best?.languageCode == "fr")
    }

    @Test @MainActor func bestAudioTrackFallsBackToFirst() {
        let manager = TrackManager()
        manager.preferredAudioLanguage = "ja"
        let tracks = [
            AudioTrack(index: 1, name: "English", languageCode: "en"),
            AudioTrack(index: 2, name: "French", languageCode: "fr"),
        ]
        let best = manager.bestAudioTrack(from: tracks)
        #expect(best?.languageCode == "en")
    }

    @Test @MainActor func bestSubtitleTrackMatchesPreferredLanguage() {
        let manager = TrackManager()
        manager.preferredSubtitleLanguage = "pt"
        let tracks = [
            SubtitleTrack(index: 1, name: "English", languageCode: "en"),
            SubtitleTrack(index: 2, name: "Portuguese", languageCode: "pt"),
        ]
        let best = manager.bestSubtitleTrack(from: tracks)
        #expect(best?.languageCode == "pt")
    }

    @Test @MainActor func bestSubtitleTrackReturnsNilWhenNoPreference() {
        let manager = TrackManager()
        manager.preferredSubtitleLanguage = nil
        let tracks = [
            SubtitleTrack(index: 1, name: "English", languageCode: "en"),
        ]
        let best = manager.bestSubtitleTrack(from: tracks)
        #expect(best == nil)
    }

    @Test @MainActor func bestSubtitleTrackReturnsNilWhenPreferenceNotFound() {
        let manager = TrackManager()
        manager.preferredSubtitleLanguage = "ja"
        let tracks = [
            SubtitleTrack(index: 1, name: "English", languageCode: "en"),
            SubtitleTrack(index: 2, name: "French", languageCode: "fr"),
        ]
        let best = manager.bestSubtitleTrack(from: tracks)
        #expect(best == nil)
    }

    // MARK: - VLC Track Detection with Empty Initial State

    @Test func parsesVLCAudioTracksReturnsEmptyForDisableOnly() {
        let names: [String] = ["Disable"]
        let indexes: [Int] = [-1]
        let tracks = TrackManager.parseVLCAudioTracks(names: names, indexes: indexes)
        #expect(tracks.isEmpty)
    }

    @Test func parsesVLCSubtitleTracksReturnsEmptyForDisableOnly() {
        let names: [String] = ["Disable"]
        let indexes: [Int] = [-1]
        let tracks = TrackManager.parseVLCSubtitleTracks(names: names, indexes: indexes)
        #expect(tracks.isEmpty)
    }

    @Test func parsesVLCAudioTracksWithMultiLanguageMKV() {
        let names: [String] = ["Disable", "English", "Spanish", "Portuguese", "Italian", "French"]
        let indexes: [Int] = [-1, 1, 2, 3, 4, 5]
        let tracks = TrackManager.parseVLCAudioTracks(names: names, indexes: indexes)
        #expect(tracks.count == 5)
        #expect(tracks[0].name == "English")
        #expect(tracks[0].languageCode == "en")
        #expect(tracks[1].name == "Spanish")
        #expect(tracks[1].languageCode == "es")
        #expect(tracks[2].name == "Portuguese")
        #expect(tracks[2].languageCode == "pt")
        #expect(tracks[3].name == "Italian")
        #expect(tracks[3].languageCode == "it")
        #expect(tracks[4].name == "French")
        #expect(tracks[4].languageCode == "fr")
    }

    @Test func parsesVLCSubtitleTracksWithMultiLanguageMKV() {
        let names: [String] = ["Disable", "English [SRT]", "Portuguese (Forced)", "Spanish"]
        let indexes: [Int] = [-1, 1, 2, 3]
        let tracks = TrackManager.parseVLCSubtitleTracks(names: names, indexes: indexes)
        #expect(tracks.count == 3)
        #expect(tracks[0].name == "English [SRT]")
        #expect(tracks[0].languageCode == "en")
        #expect(tracks[1].name == "Portuguese (Forced)")
        #expect(tracks[1].languageCode == "pt")
        #expect(tracks[2].name == "Spanish")
        #expect(tracks[2].languageCode == "es")
    }
}
