import Foundation
import SwiftData

@Model
final class FavoriteItem {
    var mediaId: String = ""
    var title: String = ""
    var overview: String = ""
    var posterPath: String?
    var backdropPath: String?
    var mediaTypeRaw: String = "movie"
    var releaseYear: Int = 0
    var voteAverage: Double = 0
    var genreIds: [Int] = []
    var dateAdded: Date = Date.now

    init(
        mediaId: String,
        title: String,
        overview: String,
        posterPath: String?,
        backdropPath: String?,
        mediaTypeRaw: String,
        releaseYear: Int,
        voteAverage: Double,
        genreIds: [Int],
        dateAdded: Date = .now
    ) {
        self.mediaId = mediaId
        self.title = title
        self.overview = overview
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.mediaTypeRaw = mediaTypeRaw
        self.releaseYear = releaseYear
        self.voteAverage = voteAverage
        self.genreIds = genreIds
        self.dateAdded = dateAdded
    }

    func toMediaItem() -> MediaItem {
        MediaItem(
            id: mediaId,
            title: title,
            overview: overview,
            posterPath: posterPath,
            backdropPath: backdropPath,
            mediaType: MediaType(rawValue: mediaTypeRaw) ?? .movie,
            releaseYear: releaseYear,
            voteAverage: voteAverage,
            genreIds: genreIds
        )
    }

    static func from(_ item: MediaItem) -> FavoriteItem {
        FavoriteItem(
            mediaId: item.id,
            title: item.title,
            overview: item.overview,
            posterPath: item.posterPath,
            backdropPath: item.backdropPath,
            mediaTypeRaw: item.mediaType.rawValue,
            releaseYear: item.releaseYear,
            voteAverage: item.voteAverage,
            genreIds: item.genreIds
        )
    }
}
