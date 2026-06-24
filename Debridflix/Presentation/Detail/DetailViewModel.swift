import SwiftUI
import os

private let logger = Logger(subsystem: "com.debridflix", category: "DetailViewModel")

@Observable @MainActor
final class DetailViewModel {
    private let catalogRepository: any CatalogRepository
    private let streamRepository: any StreamRepository
    private let favoritesRepository: any FavoritesRepository
    private let downloadManager: DownloadManager

    let mediaItem: MediaItem
    var detailedItem: MediaItem?
    var seasons: [[Episode]] = []
    var selectedSeason: Int = 0
    var isFavorite = false
    var streams: [StreamOption] = []
    var selectedQuality: String? = nil
    var selectedSource: String? = nil
    var selectedCodec: String? = nil
    var selectedLanguage: String? = nil
    var selectedSubtitleLanguage: String? = nil
    var isLoadingStreams = false
    var isLoading = true
    var errorMessage: String?
    var downloadingStreamIds: Set<String> = []
    var downloadStartedStreamId: String?

    init(
        mediaItem: MediaItem,
        catalogRepository: any CatalogRepository,
        streamRepository: any StreamRepository,
        favoritesRepository: any FavoritesRepository,
        downloadManager: DownloadManager
    ) {
        self.mediaItem = mediaItem
        self.catalogRepository = catalogRepository
        self.streamRepository = streamRepository
        self.favoritesRepository = favoritesRepository
        self.downloadManager = downloadManager
    }

    func loadDetails() async {
        isLoading = true
        errorMessage = nil

        do {
            async let detailsTask = catalogRepository.details(id: mediaItem.id, type: mediaItem.mediaType)
            async let favoriteTask = favoritesRepository.isFavorite(id: mediaItem.id)

            let (details, favorite) = try await (detailsTask, favoriteTask)
            detailedItem = details
            isFavorite = favorite

            if mediaItem.mediaType == .series {
                seasons = try await catalogRepository.seasons(seriesId: mediaItem.id)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func toggleFavorite() async {
        if isFavorite {
            await favoritesRepository.remove(id: mediaItem.id)
        } else {
            await favoritesRepository.add(detailedItem ?? mediaItem)
        }
        isFavorite.toggle()
    }

    func loadStreams(season: Int? = nil, episode: Int? = nil) async {
        isLoadingStreams = true
        errorMessage = nil
        do {
            let imdbId = detailedItem?.id ?? mediaItem.id
            logger.info("🎬 loadStreams: mediaItem.id=\(self.mediaItem.id) detailedItem.id=\(self.detailedItem?.id ?? "nil") → using imdbId=\(imdbId)")
            streams = try await streamRepository.availableStreams(
                imdbId: imdbId,
                type: mediaItem.mediaType,
                season: season,
                episode: episode
            )
            logger.info("🎬 loadStreams: got \(self.streams.count) streams")
            if streams.isEmpty {
                errorMessage = "No streams found for this title (imdbId: \(imdbId))"
            }
        } catch {
            streams = []
            logger.error("🎬 loadStreams FAILED: \(error.localizedDescription)")
            errorMessage = "Failed to load streams: \(error.localizedDescription)"
        }
        isLoadingStreams = false
    }

    var availableQualities: [String] {
        let qualities = Set(streams.map(\.quality))
        let order = ["4K", "1080p", "720p", "480p", "Unknown"]
        return order.filter { qualities.contains($0) }
    }

    var availableSources: [String] {
        let sources = Set(streams.compactMap(\.metadata.source))
        let order = ["BluRay", "WEB-DL", "WEBRip", "TS", "CAM"]
        return order.filter { sources.contains($0) }
    }

    var availableCodecs: [String] {
        let codecs = Set(streams.compactMap(\.metadata.codec))
        let order = ["H264", "H265", "AV1"]
        return order.filter { codecs.contains($0) }
    }

    var availableLanguages: [String] {
        var langs = Set<String>()
        for stream in streams {
            for lang in stream.metadata.languages {
                langs.insert(lang)
            }
        }
        return langs.sorted()
    }

    var availableSubtitleLanguages: [String] {
        var langs = Set<String>()
        for stream in streams {
            for lang in stream.metadata.subtitles {
                langs.insert(lang)
            }
        }
        return langs.sorted()
    }

    var filteredStreams: [StreamOption] {
        var result = streams
        if let q = selectedQuality {
            result = result.filter { $0.quality == q }
        }
        if let s = selectedSource {
            result = result.filter { $0.metadata.source == s }
        }
        if let c = selectedCodec {
            result = result.filter { $0.metadata.codec == c }
        }
        if let l = selectedLanguage {
            result = result.filter { $0.metadata.languages.contains(l) }
        }
        if let sub = selectedSubtitleLanguage {
            result = result.filter { $0.metadata.subtitles.isEmpty || $0.metadata.subtitles.contains(sub) }
        }
        return result
    }

    func clearFilters() {
        selectedQuality = nil
        selectedSource = nil
        selectedCodec = nil
        selectedLanguage = nil
        selectedSubtitleLanguage = nil
    }

    var currentEpisodes: [Episode] {
        guard selectedSeason < seasons.count else { return [] }
        return seasons[selectedSeason]
    }

    var displayItem: MediaItem {
        detailedItem ?? mediaItem
    }

    func startDownload(stream: StreamOption) async {
        let media = displayItem
        let record = DownloadRecord.from(
            stream: stream,
            media: media,
            episodeId: nil,
            seasonNumber: nil,
            episodeNumber: nil,
            priority: .userInitiated,
            allowedOnCellular: true
        )
        downloadingStreamIds.insert(stream.id)
        do {
            try await downloadManager.enqueue(record: record)
            downloadStartedStreamId = stream.id
        } catch {
            logger.error("Download enqueue failed: \(error.localizedDescription)")
        }
    }
}
