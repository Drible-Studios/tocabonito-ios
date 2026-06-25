// TocaBonito/Domain/Protocols/DataPortabilityService.swift
import Foundation

struct PortableBackup: Codable, Sendable {
    let version: Int
    let exportedAt: Date
    let sourceProvider: String
    let favorites: [PortableFavorite]
    let watchProgress: [PortableWatchProgress]
    let settings: [String: String]
}

struct PortableFavorite: Codable, Sendable {
    let mediaId: String
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let mediaType: String
    let releaseYear: Int
    let voteAverage: Double
    let genreIds: [Int]
    let dateAdded: Date
}

struct PortableWatchProgress: Codable, Sendable {
    let mediaId: String
    let episodeId: String?
    let currentTime: Double
    let duration: Double
    let lastWatched: Date
    let mediaTitle: String
    let mediaType: String
}

struct ImportResult: Sendable {
    let favoritesImported: Int
    let progressRecordsImported: Int
    let settingsImported: Int
    let skippedDuplicates: Int
}

protocol DataPortabilityService: Sendable {
    func exportAll() async throws -> PortableBackup
    func importAll(_ backup: PortableBackup) async throws -> ImportResult
}
