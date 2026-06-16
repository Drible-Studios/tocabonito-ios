import Foundation

struct TMDBPagedResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let page: Int
    let results: [T]
    let totalPages: Int
    let totalResults: Int
}

struct TMDBMediaResult: Decodable, Sendable {
    let id: Int
    let title: String?
    let name: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let mediaType: String?
    let releaseDate: String?
    let firstAirDate: String?
    let voteAverage: Double?
    let genreIds: [Int]?

    func toMediaItem(forcedType: MediaType? = nil) -> MediaItem {
        let resolvedTitle = title ?? name ?? "Unknown"
        let resolvedType = forcedType ?? (mediaType == "tv" ? .series : .movie)
        let dateString = releaseDate ?? firstAirDate ?? ""
        let year = Int(dateString.prefix(4)) ?? 0

        return MediaItem(
            id: "\(id)",
            title: resolvedTitle,
            overview: overview ?? "",
            posterPath: posterPath,
            backdropPath: backdropPath,
            mediaType: resolvedType,
            releaseYear: year,
            voteAverage: voteAverage ?? 0,
            genreIds: genreIds ?? []
        )
    }
}

struct TMDBMovieDetails: Decodable, Sendable {
    let id: Int
    let imdbId: String?
    let title: String
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double?
    let genres: [TMDBGenre]?

    func toMediaItem() -> MediaItem {
        let year = Int((releaseDate ?? "").prefix(4)) ?? 0
        return MediaItem(
            id: imdbId ?? "\(id)",
            title: title,
            overview: overview ?? "",
            posterPath: posterPath,
            backdropPath: backdropPath,
            mediaType: .movie,
            releaseYear: year,
            voteAverage: voteAverage ?? 0,
            genreIds: genres?.map(\.id) ?? []
        )
    }
}

struct TMDBSeriesDetails: Decodable, Sendable {
    let id: Int
    let name: String
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let firstAirDate: String?
    let voteAverage: Double?
    let genres: [TMDBGenre]?
    let numberOfSeasons: Int?
    let externalIds: TMDBExternalIds?

    func toMediaItem() -> MediaItem {
        let year = Int((firstAirDate ?? "").prefix(4)) ?? 0
        return MediaItem(
            id: externalIds?.imdbId ?? "\(id)",
            title: name,
            overview: overview ?? "",
            posterPath: posterPath,
            backdropPath: backdropPath,
            mediaType: .series,
            releaseYear: year,
            voteAverage: voteAverage ?? 0,
            genreIds: genres?.map(\.id) ?? []
        )
    }
}

struct TMDBGenre: Decodable, Sendable {
    let id: Int
    let name: String
}

struct TMDBExternalIds: Decodable, Sendable {
    let imdbId: String?
}

struct TMDBSeasonResponse: Decodable, Sendable {
    let seasonNumber: Int
    let episodes: [TMDBEpisode]
}

struct TMDBEpisode: Decodable, Sendable {
    let id: Int
    let name: String
    let overview: String?
    let seasonNumber: Int
    let episodeNumber: Int
    let stillPath: String?
    let airDate: String?

    func toEpisode() -> Episode {
        Episode(
            id: "\(id)",
            name: name,
            overview: overview ?? "",
            seasonNumber: seasonNumber,
            episodeNumber: episodeNumber,
            stillPath: stillPath,
            airDate: airDate
        )
    }
}

struct TMDBGenreListResponse: Decodable, Sendable {
    let genres: [TMDBGenreItem]
}

struct TMDBGenreItem: Decodable, Sendable {
    let id: Int
    let name: String

    func toGenre() -> Genre {
        Genre(id: id, name: name)
    }
}
