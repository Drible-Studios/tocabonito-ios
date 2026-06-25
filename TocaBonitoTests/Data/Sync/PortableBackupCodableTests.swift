// TocaBonitoTests/Data/Sync/PortableBackupCodableTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("PortableBackup Codable")
struct PortableBackupCodableTests {

    @Test func encodeDecodeRoundtrip() throws {
        let backup = PortableBackup(
            version: 1,
            exportedAt: Date(timeIntervalSince1970: 1000000),
            sourceProvider: "cloudkit",
            favorites: [
                PortableFavorite(
                    mediaId: "tt1234",
                    title: "Test Movie",
                    overview: "A test",
                    posterPath: "/poster.jpg",
                    backdropPath: nil,
                    mediaType: "movie",
                    releaseYear: 2024,
                    voteAverage: 8.5,
                    genreIds: [28, 12],
                    dateAdded: Date(timeIntervalSince1970: 900000)
                )
            ],
            watchProgress: [
                PortableWatchProgress(
                    mediaId: "tt5678",
                    episodeId: "s1e3",
                    currentTime: 1500,
                    duration: 3600,
                    lastWatched: Date(timeIntervalSince1970: 950000),
                    mediaTitle: "Test Series",
                    mediaType: "series"
                )
            ],
            settings: ["tocabonito_preferred_codec": "H265", "tocabonito_boost_pt_audio": "true"]
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(PortableBackup.self, from: data)

        #expect(decoded.version == 1)
        #expect(decoded.sourceProvider == "cloudkit")
        #expect(decoded.favorites.count == 1)
        #expect(decoded.favorites[0].mediaId == "tt1234")
        #expect(decoded.favorites[0].genreIds == [28, 12])
        #expect(decoded.watchProgress.count == 1)
        #expect(decoded.watchProgress[0].episodeId == "s1e3")
        #expect(decoded.watchProgress[0].currentTime == 1500)
        #expect(decoded.settings["tocabonito_preferred_codec"] == "H265")
    }

    @Test func emptyBackupEncodesCorrectly() throws {
        let backup = PortableBackup(
            version: 1,
            exportedAt: Date(timeIntervalSince1970: 1000000),
            sourceProvider: "cloudkit",
            favorites: [],
            watchProgress: [],
            settings: [:]
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(PortableBackup.self, from: data)

        #expect(decoded.favorites.isEmpty)
        #expect(decoded.watchProgress.isEmpty)
        #expect(decoded.settings.isEmpty)
    }

    @Test func versionFieldPresent() throws {
        let backup = PortableBackup(
            version: 2,
            exportedAt: .now,
            sourceProvider: "firebase",
            favorites: [],
            watchProgress: [],
            settings: [:]
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        #expect(json?["version"] as? Int == 2)
        #expect(json?["sourceProvider"] as? String == "firebase")
    }
}
