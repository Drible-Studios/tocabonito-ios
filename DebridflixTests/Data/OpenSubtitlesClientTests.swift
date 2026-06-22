import Testing
import Foundation
@testable import Debridflix

@Suite("OpenSubtitles Models")
struct OpenSubtitlesModelsTests {

    @Test func parseSearchResponse_decodesCorrectly() throws {
        let json = """
        {
            "total_pages": 1,
            "total_count": 2,
            "per_page": 60,
            "page": 1,
            "data": [
                {
                    "id": "4518633",
                    "type": "subtitle",
                    "attributes": {
                        "subtitle_id": "4518633",
                        "language": "pt-br",
                        "download_count": 15643,
                        "hearing_impaired": false,
                        "release": "Avatar.Fire.and.Ash.2025.2160p.WEB-DL",
                        "files": [
                            {
                                "file_id": 7654321,
                                "cd_number": 1,
                                "file_name": "Avatar.Fire.and.Ash.2025.srt"
                            }
                        ]
                    }
                },
                {
                    "id": "4518634",
                    "type": "subtitle",
                    "attributes": {
                        "subtitle_id": "4518634",
                        "language": "en",
                        "download_count": 98000,
                        "hearing_impaired": true,
                        "release": "Avatar.Fire.and.Ash.2025.BluRay",
                        "files": [
                            {
                                "file_id": 7654322,
                                "cd_number": 1,
                                "file_name": "Avatar.Fire.and.Ash.2025.eng.srt"
                            }
                        ]
                    }
                }
            ]
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(OSSearchResponse.self, from: json)

        #expect(response.totalCount == 2)
        #expect(response.data.count == 2)
        #expect(response.data[0].attributes.language == "pt-br")
        #expect(response.data[0].attributes.files[0].fileId == 7654321)
        #expect(response.data[1].attributes.hearingImpaired == true)
        #expect(response.data[1].attributes.downloadCount == 98000)
    }

    @Test func parseLoginResponse_decodesCorrectly() throws {
        let json = """
        {
            "user": { "allowed_downloads": 20, "vip": false },
            "token": "eyJhbGciOiJIUzI1NiJ9.abc123"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(OSLoginResponse.self, from: json)

        #expect(response.token == "eyJhbGciOiJIUzI1NiJ9.abc123")
    }

    @Test func parseDownloadResponse_decodesCorrectly() throws {
        let json = """
        {
            "link": "https://dl.opensubtitles.org/en/download/sub/12345",
            "file_name": "subtitle.srt",
            "requests": 5,
            "remaining": 15,
            "reset_time_utc": "2026-06-23T00:00:00.000Z"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(OSDownloadResponse.self, from: json)

        #expect(response.link == "https://dl.opensubtitles.org/en/download/sub/12345")
        #expect(response.remaining == 15)
    }

    @Test func searchURL_movie_constructedCorrectly() {
        let client = OpenSubtitlesClient(apiKey: "test-key", httpClient: HTTPClient())
        let url = client.searchURL(imdbId: "tt1234567", season: nil, episode: nil, languages: ["pt-br", "en"])

        #expect(url.absoluteString.contains("imdb_id=1234567"))
        #expect(url.absoluteString.contains("languages=pt-br%2Cen") || url.absoluteString.contains("languages=pt-br,en"))
        #expect(!url.absoluteString.contains("season_number"))
    }

    @Test func searchURL_series_includesSeasonEpisode() {
        let client = OpenSubtitlesClient(apiKey: "test-key", httpClient: HTTPClient())
        let url = client.searchURL(imdbId: "tt0944947", season: 2, episode: 5, languages: ["en"])

        #expect(url.absoluteString.contains("imdb_id=0944947"))
        #expect(url.absoluteString.contains("season_number=2"))
        #expect(url.absoluteString.contains("episode_number=5"))
    }
}
