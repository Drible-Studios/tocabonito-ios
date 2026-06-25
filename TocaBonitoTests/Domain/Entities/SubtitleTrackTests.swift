import Testing
@testable import TocaBonito

@Suite("SubtitleTrack")
struct SubtitleTrackTests {

    @Test func initializesWithProperties() {
        let track = SubtitleTrack(index: 2, name: "Portuguese", languageCode: "pt")
        #expect(track.index == 2)
        #expect(track.name == "Portuguese")
        #expect(track.languageCode == "pt")
    }

    @Test func disabledTrackRepresentsOff() {
        let disabled = SubtitleTrack.disabled
        #expect(disabled.index == -1)
        #expect(disabled.name == "Off")
        #expect(disabled.languageCode == nil)
    }

    @Test func displayNameUsesName() {
        let track = SubtitleTrack(index: 1, name: "English [SRT]", languageCode: "en")
        #expect(track.displayName == "English [SRT]")
    }

    @Test func equatableByIndex() {
        let a = SubtitleTrack(index: 3, name: "Francais", languageCode: "fr")
        let b = SubtitleTrack(index: 3, name: "French", languageCode: "fr")
        #expect(a == b)
    }

    @Test func identifiableById() {
        let track = SubtitleTrack(index: 5, name: "Spanish", languageCode: "es")
        #expect(track.id == 5)
    }
}
