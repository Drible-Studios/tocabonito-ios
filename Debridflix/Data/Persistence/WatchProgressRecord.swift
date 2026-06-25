import Foundation
import SwiftData

@Model
final class WatchProgressRecord {
    var progressId: String = ""
    var mediaId: String = ""
    var mediaTitle: String = ""
    var mediaOverview: String = ""
    var mediaPosterPath: String?
    var mediaBackdropPath: String?
    var mediaTypeRaw: String = "movie"
    var mediaReleaseYear: Int = 0
    var mediaVoteAverage: Double = 0
    var mediaGenreIds: [Int] = []
    var currentTime: Double = 0
    var duration: Double = 0
    var lastWatched: Date = Date.now
    var episodeId: String?

    init(
        progressId: String,
        mediaId: String,
        mediaTitle: String,
        mediaOverview: String,
        mediaPosterPath: String?,
        mediaBackdropPath: String?,
        mediaTypeRaw: String,
        mediaReleaseYear: Int,
        mediaVoteAverage: Double,
        mediaGenreIds: [Int],
        currentTime: Double,
        duration: Double,
        lastWatched: Date,
        episodeId: String?
    ) {
        self.progressId = progressId
        self.mediaId = mediaId
        self.mediaTitle = mediaTitle
        self.mediaOverview = mediaOverview
        self.mediaPosterPath = mediaPosterPath
        self.mediaBackdropPath = mediaBackdropPath
        self.mediaTypeRaw = mediaTypeRaw
        self.mediaReleaseYear = mediaReleaseYear
        self.mediaVoteAverage = mediaVoteAverage
        self.mediaGenreIds = mediaGenreIds
        self.currentTime = currentTime
        self.duration = duration
        self.lastWatched = lastWatched
        self.episodeId = episodeId
    }

    func toWatchProgress() -> WatchProgress {
        let mediaItem = MediaItem(
            id: mediaId,
            title: mediaTitle,
            overview: mediaOverview,
            posterPath: mediaPosterPath,
            backdropPath: mediaBackdropPath,
            mediaType: MediaType(rawValue: mediaTypeRaw) ?? .movie,
            releaseYear: mediaReleaseYear,
            voteAverage: mediaVoteAverage,
            genreIds: mediaGenreIds
        )
        return WatchProgress(
            id: progressId,
            mediaItem: mediaItem,
            currentTime: currentTime,
            duration: duration,
            lastWatched: lastWatched,
            episodeId: episodeId
        )
    }

    static func from(_ progress: WatchProgress) -> WatchProgressRecord {
        WatchProgressRecord(
            progressId: progress.id,
            mediaId: progress.mediaItem.id,
            mediaTitle: progress.mediaItem.title,
            mediaOverview: progress.mediaItem.overview,
            mediaPosterPath: progress.mediaItem.posterPath,
            mediaBackdropPath: progress.mediaItem.backdropPath,
            mediaTypeRaw: progress.mediaItem.mediaType.rawValue,
            mediaReleaseYear: progress.mediaItem.releaseYear,
            mediaVoteAverage: progress.mediaItem.voteAverage,
            mediaGenreIds: progress.mediaItem.genreIds,
            currentTime: progress.currentTime,
            duration: progress.duration,
            lastWatched: progress.lastWatched,
            episodeId: progress.episodeId
        )
    }
}
