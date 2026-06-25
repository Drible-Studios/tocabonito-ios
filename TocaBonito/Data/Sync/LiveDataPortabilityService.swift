// TocaBonito/Data/Sync/LiveDataPortabilityService.swift
import Foundation

final class LiveDataPortabilityService: DataPortabilityService, @unchecked Sendable {
    private let favoritesRepo: any FavoritesRepository
    private let progressRepo: any ProgressRepository
    private let settingsStore: any KeyValueStore

    private let exportableSettingsKeys = [
        "tocabonito_preferred_audio_language",
        "tocabonito_preferred_subtitle_language",
        "tocabonito_autoplay_next_episode",
        "tocabonito_download_preferred_quality",
        "tocabonito_download_cellular",
        "tocabonito_preferred_codec",
        "tocabonito_preferred_source",
        "tocabonito_boost_pt_audio",
    ]

    init(
        favoritesRepo: any FavoritesRepository,
        progressRepo: any ProgressRepository,
        settingsStore: any KeyValueStore
    ) {
        self.favoritesRepo = favoritesRepo
        self.progressRepo = progressRepo
        self.settingsStore = settingsStore
    }

    func exportAll() async throws -> PortableBackup {
        let favorites = await favoritesRepo.all()
        let progress = await progressRepo.continueWatching()

        let portableFavorites = favorites.map { item in
            PortableFavorite(
                mediaId: item.id,
                title: item.title,
                overview: item.overview,
                posterPath: item.posterPath,
                backdropPath: item.backdropPath,
                mediaType: item.mediaType.rawValue,
                releaseYear: item.releaseYear,
                voteAverage: item.voteAverage,
                genreIds: item.genreIds,
                dateAdded: .now
            )
        }

        let portableProgress = progress.map { wp in
            PortableWatchProgress(
                mediaId: wp.mediaItem.id,
                episodeId: wp.episodeId,
                currentTime: wp.currentTime,
                duration: wp.duration,
                lastWatched: wp.lastWatched,
                mediaTitle: wp.mediaItem.title,
                mediaType: wp.mediaItem.mediaType.rawValue
            )
        }

        var settings: [String: String] = [:]
        for key in exportableSettingsKeys {
            if let value = settingsStore.string(forKey: key) {
                settings[key] = value
            }
        }

        return PortableBackup(
            version: 1,
            exportedAt: .now,
            sourceProvider: "local",
            favorites: portableFavorites,
            watchProgress: portableProgress,
            settings: settings
        )
    }

    func importAll(_ backup: PortableBackup) async throws -> ImportResult {
        var favoritesImported = 0
        var skippedDuplicates = 0

        for fav in backup.favorites {
            let exists = await favoritesRepo.isFavorite(id: fav.mediaId)
            if exists {
                skippedDuplicates += 1
                continue
            }
            let item = MediaItem(
                id: fav.mediaId,
                title: fav.title,
                overview: fav.overview,
                posterPath: fav.posterPath,
                backdropPath: fav.backdropPath,
                mediaType: MediaType(rawValue: fav.mediaType) ?? .movie,
                releaseYear: fav.releaseYear,
                voteAverage: fav.voteAverage,
                genreIds: fav.genreIds
            )
            await favoritesRepo.add(item)
            favoritesImported += 1
        }

        var progressImported = 0
        for wp in backup.watchProgress {
            let existing = await progressRepo.get(mediaId: wp.mediaId, episodeId: wp.episodeId)
            if let existing, existing.lastWatched >= wp.lastWatched {
                skippedDuplicates += 1
                continue
            }
            let mediaItem = MediaItem(
                id: wp.mediaId,
                title: wp.mediaTitle,
                overview: "",
                posterPath: nil,
                backdropPath: nil,
                mediaType: MediaType(rawValue: wp.mediaType) ?? .movie,
                releaseYear: 0,
                voteAverage: 0,
                genreIds: []
            )
            let progressRecord = WatchProgress(
                id: "\(wp.mediaId)_\(wp.episodeId ?? "")",
                mediaItem: mediaItem,
                currentTime: wp.currentTime,
                duration: wp.duration,
                lastWatched: wp.lastWatched,
                episodeId: wp.episodeId
            )
            await progressRepo.save(progress: progressRecord)
            progressImported += 1
        }

        var settingsImported = 0
        for (key, value) in backup.settings {
            guard exportableSettingsKeys.contains(key) else { continue }
            settingsStore.set(value, forKey: key)
            settingsImported += 1
        }

        return ImportResult(
            favoritesImported: favoritesImported,
            progressRecordsImported: progressImported,
            settingsImported: settingsImported,
            skippedDuplicates: skippedDuplicates
        )
    }
}
