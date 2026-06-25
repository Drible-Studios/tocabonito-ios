import Testing
@testable import TocaBonito

@Suite("WatchProgress")
struct WatchProgressTests {

    private func makeMedia(id: String = "tt123") -> MediaItem {
        MediaItem(
            id: id,
            title: "Test Movie",
            overview: "Overview",
            posterPath: nil,
            backdropPath: nil,
            mediaType: .movie,
            releaseYear: 2026,
            voteAverage: 7.5,
            genreIds: [28]
        )
    }

    @Test func percentComplete_calculatesCorrectly() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 600, duration: 3600,
            lastWatched: .now, episodeId: nil
        )
        #expect(progress.percentComplete == 600.0 / 3600.0)
    }

    @Test func percentComplete_zeroDuration_returnsZero() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 100, duration: 0,
            lastWatched: .now, episodeId: nil
        )
        #expect(progress.percentComplete == 0)
    }

    @Test func shouldShowInContinueWatching_underTwoMinutes_false() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 60, duration: 3600,
            lastWatched: .now, episodeId: nil
        )
        #expect(!progress.shouldShowInContinueWatching)
    }

    @Test func shouldShowInContinueWatching_overTwoMinutes_true() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 180, duration: 3600,
            lastWatched: .now, episodeId: nil
        )
        #expect(progress.shouldShowInContinueWatching)
    }

    @Test func shouldShowInContinueWatching_almostFinished_false() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 3300, duration: 3600,
            lastWatched: .now, episodeId: nil
        )
        #expect(!progress.shouldShowInContinueWatching)
    }

    @Test func isFinished_under90Percent_false() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 3000, duration: 3600,
            lastWatched: .now, episodeId: nil
        )
        #expect(!progress.isFinished)
    }

    @Test func isFinished_over90Percent_true() {
        let progress = WatchProgress(
            id: "tt123", mediaItem: makeMedia(),
            currentTime: 3300, duration: 3600,
            lastWatched: .now, episodeId: nil
        )
        #expect(progress.isFinished)
    }
}
