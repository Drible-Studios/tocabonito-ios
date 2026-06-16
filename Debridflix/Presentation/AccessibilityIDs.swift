import Foundation

enum AccessibilityID {
    enum Tab {
        static let home = "tab.home"
        static let explore = "tab.explore"
        static let search = "tab.search"
        static let myList = "tab.myList"
    }

    enum Home {
        static let heroBanner = "home.heroBanner"
        static let heroPlayButton = "home.heroPlay"
        static let heroMoreInfoButton = "home.heroMoreInfo"
        static let continueWatchingSection = "home.continueWatching"
        static let trendingSection = "home.trending"
        static let popularMoviesSection = "home.popularMovies"
        static let popularSeriesSection = "home.popularSeries"
    }

    enum Detail {
        static let playButton = "detail.play"
        static let myListButton = "detail.myList"
        static let title = "detail.title"
        static let qualityFilterAll = "detail.filter.all"
        static func qualityFilter(_ quality: String) -> String { "detail.filter.\(quality)" }
        static func sourceFilter(_ source: String) -> String { "detail.filter.source.\(source)" }
        static func codecFilter(_ codec: String) -> String { "detail.filter.codec.\(codec)" }
        static func languageFilter(_ language: String) -> String { "detail.filter.lang.\(language)" }
        static func streamRow(_ index: Int) -> String { "detail.stream.\(index)" }
    }

    enum Explore {
        static let typePickerMovies = "explore.picker.movies"
        static let typePickerSeries = "explore.picker.series"
        static let filterButton = "explore.filter"
        static func genreRow(_ id: Int) -> String { "explore.genre.\(id)" }
    }

    enum Player {
        static let view = "player.view"
        static let playPauseButton = "player.playPause"
        static let seekForwardButton = "player.seekForward"
        static let seekBackwardButton = "player.seekBackward"
        static let progressSlider = "player.progressSlider"
        static let currentTimeLabel = "player.currentTime"
        static let durationLabel = "player.duration"
        static let loadingIndicator = "player.loading"
        static let errorMessage = "player.error"
        static let statusMessage = "player.status"
        static let trackButton = "player.trackButton"
        static let trackSheet = "player.trackSheet"
        static let audioSection = "player.trackSheet.audio"
        static let subtitleSection = "player.trackSheet.subtitle"
        static let subtitleDelaySection = "player.trackSheet.subtitleDelay"
        static let subtitleDelayValue = "player.trackSheet.subtitleDelayValue"
        static let subtitleDelayIncrement = "player.trackSheet.subtitleDelayIncrement"
        static let subtitleDelayDecrement = "player.trackSheet.subtitleDelayDecrement"
        static let subtitleDelayReset = "player.trackSheet.subtitleDelayReset"
        static func audioTrackRow(_ index: Int) -> String { "player.trackSheet.audio.\(index)" }
        static func subtitleTrackRow(_ index: Int) -> String { "player.trackSheet.subtitle.\(index)" }
    }

    enum Search {
        static let searchField = "search.field"
        static let resultsGrid = "search.results"
        static let emptyState = "search.empty"
    }

    enum MyList {
        static let grid = "myList.grid"
        static let emptyState = "myList.empty"
    }
}
