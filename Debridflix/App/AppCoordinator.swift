import SwiftUI
import os

private let logger = Logger(subsystem: "com.debridflix", category: "Navigation")

enum AppTab: Hashable {
    case home
    case explore
    case search
    case downloads
    case myList
}

enum AppRoute: Hashable, Identifiable {
    case detail(MediaItem)
    case player(streamOption: StreamOption, mediaItem: MediaItem, episodeId: String?)
    case settings

    var id: String {
        switch self {
        case .detail(let item):
            return "detail_\(item.id)"
        case .player(let streamOption, let mediaItem, let episodeId):
            return "player_\(streamOption.id)_\(mediaItem.id)_\(episodeId ?? "")"
        case .settings:
            return "settings"
        }
    }

    static func == (lhs: AppRoute, rhs: AppRoute) -> Bool {
        switch (lhs, rhs) {
        case (.detail(let a), .detail(let b)):
            return a.id == b.id
        case (.player(let so1, let mi1, let ep1), .player(let so2, let mi2, let ep2)):
            return so1.id == so2.id && mi1.id == mi2.id && ep1 == ep2
        case (.settings, .settings):
            return true
        default:
            return false
        }
    }

    func hash(into hasher: inout Hasher) {
        switch self {
        case .detail(let item):
            hasher.combine("detail")
            hasher.combine(item.id)
        case .player(let streamOption, let mediaItem, let episodeId):
            hasher.combine("player")
            hasher.combine(streamOption.id)
            hasher.combine(mediaItem.id)
            hasher.combine(episodeId)
        case .settings:
            hasher.combine("settings")
        }
    }
}

@Observable @MainActor
final class AppCoordinator {
    var selectedTab: AppTab = .home
    var homePath = NavigationPath()
    var explorePath = NavigationPath()
    var searchPath = NavigationPath()
    var downloadsPath = NavigationPath()
    var myListPath = NavigationPath()
    var playerRoute: AppRoute?

    init() {
        if !SettingsViewModel.keysAreConfigured {
            homePath.append(AppRoute.settings)
        }
    }

    func navigateToDetail(_ item: MediaItem) {
        switch selectedTab {
        case .home:
            homePath.append(AppRoute.detail(item))
        case .explore:
            explorePath.append(AppRoute.detail(item))
        case .search:
            searchPath.append(AppRoute.detail(item))
        case .downloads:
            downloadsPath.append(AppRoute.detail(item))
        case .myList:
            myListPath.append(AppRoute.detail(item))
        }
    }

    var currentStreams: [StreamOption] = []
    var preferredLanguage: String?
    var preferredSubtitleLanguage: String?
    var resolvedImdbId: String?

    func presentPlayer(streamOption: StreamOption, mediaItem: MediaItem, episodeId: String? = nil, allStreams: [StreamOption] = [], preferredLanguage: String? = nil, preferredSubtitleLanguage: String? = nil, resolvedImdbId: String? = nil) {
        logger.info("🧭 presentPlayer: \(mediaItem.title) hash=\(streamOption.infoHash.prefix(8))... fileIdx=\(streamOption.fileIndex) totalStreams=\(allStreams.count)")
        currentStreams = allStreams
        self.preferredLanguage = preferredLanguage
        self.preferredSubtitleLanguage = preferredSubtitleLanguage
        self.resolvedImdbId = resolvedImdbId
        playerRoute = .player(streamOption: streamOption, mediaItem: mediaItem, episodeId: episodeId)
    }

    func dismissPlayer() {
        playerRoute = nil
    }

    func navigateToSettings() {
        homePath.append(AppRoute.settings)
        selectedTab = .home
    }
}
