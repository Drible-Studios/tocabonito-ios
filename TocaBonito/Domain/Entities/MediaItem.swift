import Foundation

enum MediaType: String, Sendable, Codable {
    case movie
    case series
}

struct MediaItem: Sendable, Identifiable, Hashable {
    let id: String
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let mediaType: MediaType
    let releaseYear: Int
    let voteAverage: Double
    let genreIds: [Int]

    var imdbId: String { id }
    var isMovie: Bool { mediaType == .movie }

    private static let imageBaseURL = "https://image.tmdb.org/t/p/"

    var posterURL: URL? {
        guard let posterPath else { return nil }
        return URL(string: "\(Self.imageBaseURL)w500\(posterPath)")
    }

    var backdropURL: URL? {
        guard let backdropPath else { return nil }
        return URL(string: "\(Self.imageBaseURL)original\(backdropPath)")
    }
}
