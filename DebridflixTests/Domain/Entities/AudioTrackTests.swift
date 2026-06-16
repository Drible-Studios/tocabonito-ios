import Testing
@testable import Debridflix

@Suite("AudioTrack")
struct AudioTrackTests {

    @Test func initializesWithProperties() {
        let track = AudioTrack(index: 1, name: "English", languageCode: "en")
        #expect(track.index == 1)
        #expect(track.name == "English")
        #expect(track.languageCode == "en")
    }

    @Test func displayNameFallsBackToTrackIndex() {
        let track = AudioTrack(index: 2, name: "Track 3", languageCode: nil)
        #expect(track.displayName == "Track 3")
    }

    @Test func displayNameUsesNameWhenAvailable() {
        let track = AudioTrack(index: 0, name: "English (Stereo)", languageCode: "en")
        #expect(track.displayName == "English (Stereo)")
    }

    @Test func disabledTrackHasNegativeIndex() {
        let disabled = AudioTrack.disabled
        #expect(disabled.index == -1)
        #expect(disabled.name == "Off")
    }

    @Test func equatableByIndex() {
        let a = AudioTrack(index: 1, name: "English", languageCode: "en")
        let b = AudioTrack(index: 1, name: "English (5.1)", languageCode: "en")
        #expect(a == b)
    }

    @Test func identifiableById() {
        let track = AudioTrack(index: 3, name: "French", languageCode: "fr")
        #expect(track.id == 3)
    }
}
