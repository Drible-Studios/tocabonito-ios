import Testing
@testable import TocaBonito

@Test func mediaItemMovie_hasCorrectType() {
    let item = MediaItem(
        id: "tt0111161",
        title: "The Shawshank Redemption",
        overview: "Two imprisoned men bond over years.",
        posterPath: "/q6y0Go1tsGEsmtFryDOJo3dEmqu.jpg",
        backdropPath: "/kXfqcdQKsToO0OUXHcrrNCHDBzO.jpg",
        mediaType: .movie,
        releaseYear: 1994,
        voteAverage: 8.7,
        genreIds: [18, 80]
    )
    #expect(item.mediaType == .movie)
    #expect(item.imdbId == "tt0111161")
    #expect(item.isMovie)
}

@Test func mediaItemSeries_hasCorrectType() {
    let item = MediaItem(
        id: "tt0903747",
        title: "Breaking Bad",
        overview: "A chemistry teacher turns to crime.",
        posterPath: "/ggFHVNu6YYI5L9pCfOacjizRGt.jpg",
        backdropPath: "/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg",
        mediaType: .series,
        releaseYear: 2008,
        voteAverage: 9.5,
        genreIds: [18, 80]
    )
    #expect(item.mediaType == .series)
    #expect(!item.isMovie)
}

@Test func mediaItem_fullPosterURL() {
    let item = MediaItem(
        id: "tt0111161",
        title: "Test",
        overview: "",
        posterPath: "/q6y0Go1tsGEsmtFryDOJo3dEmqu.jpg",
        backdropPath: nil,
        mediaType: .movie,
        releaseYear: 2024,
        voteAverage: 7.0,
        genreIds: []
    )
    #expect(item.posterURL?.absoluteString == "https://image.tmdb.org/t/p/w500/q6y0Go1tsGEsmtFryDOJo3dEmqu.jpg")
}

@Test func mediaItem_nilPosterPath_returnsNilURL() {
    let item = MediaItem(
        id: "tt0111161",
        title: "Test",
        overview: "",
        posterPath: nil,
        backdropPath: nil,
        mediaType: .movie,
        releaseYear: 2024,
        voteAverage: 7.0,
        genreIds: []
    )
    #expect(item.posterURL == nil)
}

@Test func watchProgress_continueWatchingLogic() {
    let item = MediaItem(
        id: "tt0111161", title: "Test", overview: "",
        posterPath: nil, backdropPath: nil, mediaType: .movie,
        releaseYear: 2024, voteAverage: 7.0, genreIds: []
    )

    let tooEarly = WatchProgress(
        id: "1", mediaItem: item, currentTime: 60,
        duration: 7200, lastWatched: .now, episodeId: nil
    )
    #expect(!tooEarly.shouldShowInContinueWatching)

    let inProgress = WatchProgress(
        id: "2", mediaItem: item, currentTime: 3600,
        duration: 7200, lastWatched: .now, episodeId: nil
    )
    #expect(inProgress.shouldShowInContinueWatching)
    #expect(!inProgress.isFinished)

    let almostDone = WatchProgress(
        id: "3", mediaItem: item, currentTime: 6600,
        duration: 7200, lastWatched: .now, episodeId: nil
    )
    #expect(!almostDone.shouldShowInContinueWatching)
    #expect(almostDone.isFinished)
}

@Test func streamOption_magnetLink() {
    let option = StreamOption(
        title: "Movie.2024.1080p",
        quality: "1080p",
        size: "2.1 GB",
        infoHash: "abc123def456",
        fileIndex: 0
    )
    #expect(option.magnetLink == "magnet:?xt=urn:btih:abc123def456")
    #expect(option.id == "abc123def456:0:Movie.2024.1080p")
}
