import Testing
import Foundation
@testable import Debridflix

@Suite("PlayerSubtitlePrefetch")
struct PlayerSubtitlePrefetchTests {

    @Test func parsesStremioSubtitleResponse() throws {
        let json = """
        {"subtitles":[
            {"id":"1","url":"https://example.com/eng.srt","lang":"eng"},
            {"id":"2","url":"https://example.com/pob.srt","lang":"pob"},
            {"id":"3","url":"https://example.com/spa.srt","lang":"spa"}
        ]}
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(StremioSubtitleResponse.self, from: json)
        #expect(response.subtitles.count == 3)
        #expect(response.subtitles[0].lang == "eng")
        #expect(response.subtitles[1].lang == "pob")
    }

    @Test func selectsPreferredSubtitleFromResponse() {
        let subs = [
            StremioSubtitle(id: "1", url: "https://example.com/eng.srt", lang: "eng"),
            StremioSubtitle(id: "2", url: "https://example.com/pob.srt", lang: "pob"),
            StremioSubtitle(id: "3", url: "https://example.com/spa.srt", lang: "spa"),
        ]
        let preferred = SubtitlePrefetcher.selectPreferred(from: subs, preferredLanguage: "pt")
        #expect(preferred?.lang == "pob")
    }

    @Test func selectsPreferredReturnsNilWhenNoMatch() {
        let subs = [
            StremioSubtitle(id: "1", url: "https://example.com/eng.srt", lang: "eng"),
        ]
        let preferred = SubtitlePrefetcher.selectPreferred(from: subs, preferredLanguage: "ja")
        #expect(preferred == nil)
    }

    @Test func mapsLanguageCodeToStremio() {
        #expect(SubtitlePrefetcher.mapToStremioCode("pt") == "pob")
        #expect(SubtitlePrefetcher.mapToStremioCode("en") == "eng")
        #expect(SubtitlePrefetcher.mapToStremioCode("es") == "spa")
        #expect(SubtitlePrefetcher.mapToStremioCode("fr") == "fre")
        #expect(SubtitlePrefetcher.mapToStremioCode("de") == "ger")
    }

    @Test func stremioLanguageNameReturnsReadableName() {
        #expect(SubtitlePrefetcher.languageName(for: "pob") == "Português (BR)")
        #expect(SubtitlePrefetcher.languageName(for: "eng") == "English")
        #expect(SubtitlePrefetcher.languageName(for: "spa") == "Español")
    }

    @Test func stremioToISOConvertsCorrectly() {
        #expect(SubtitlePrefetcher.stremioToISO("pob") == "pt")
        #expect(SubtitlePrefetcher.stremioToISO("eng") == "en")
        #expect(SubtitlePrefetcher.stremioToISO("fre") == "fr")
        #expect(SubtitlePrefetcher.stremioToISO("ger") == "de")
    }

    @Test func availableLanguagesReturnsUniqueLanguages() {
        let subs = [
            StremioSubtitle(id: "1", url: "https://a.com/1.srt", lang: "eng"),
            StremioSubtitle(id: "2", url: "https://a.com/2.srt", lang: "eng"),
            StremioSubtitle(id: "3", url: "https://a.com/3.srt", lang: "pob"),
            StremioSubtitle(id: "4", url: "https://a.com/4.srt", lang: "spa"),
        ]
        let langs = SubtitlePrefetcher.availableLanguages(from: subs)
        #expect(langs.count == 3)
        #expect(langs.contains("eng"))
        #expect(langs.contains("pob"))
        #expect(langs.contains("spa"))
    }
}
