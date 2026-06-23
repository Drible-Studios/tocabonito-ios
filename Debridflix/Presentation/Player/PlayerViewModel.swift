import AVKit
import MobileVLCKit
import SwiftUI
import os

private let logger = Logger(subsystem: "com.debridflix", category: "Player")

enum ActivePlayer {
    case av(AVPlayer)
    case vlc(VLCMediaPlayer)
}

struct StremioSubtitleResponse: Decodable, Sendable {
    let subtitles: [StremioSubtitle]
}

struct StremioSubtitle: Decodable, Sendable {
    let id: String
    let url: String
    let lang: String
}

enum SubtitlePrefetcher {
    static func mapToStremioCode(_ isoCode: String) -> String {
        switch isoCode.lowercased() {
        case "pt", "por": return "pob"
        case "en", "eng": return "eng"
        case "es", "spa": return "spa"
        case "fr", "fra", "fre": return "fre"
        case "de", "deu", "ger": return "ger"
        case "it", "ita": return "ita"
        case "ru", "rus": return "rus"
        case "ja", "jpn": return "jpn"
        case "ko", "kor": return "kor"
        case "zh", "zho", "chi": return "zho"
        case "nl", "nld", "dut": return "nld"
        case "pl", "pol": return "pol"
        case "tr", "tur": return "tur"
        default: return isoCode.lowercased()
        }
    }

    static func languageName(for code: String) -> String {
        switch code {
        case "pob": return "Português (BR)"
        case "por": return "Português"
        case "eng": return "English"
        case "spa": return "Español"
        case "fre": return "Français"
        case "ger": return "Deutsch"
        case "ita": return "Italiano"
        case "rus": return "Русский"
        case "jpn": return "日本語"
        case "kor": return "한국어"
        case "zho": return "中文"
        case "nld": return "Nederlands"
        case "pol": return "Polski"
        case "tur": return "Türkçe"
        case "ara": return "العربية"
        default: return code.uppercased()
        }
    }

    static func stremioToISO(_ code: String) -> String {
        switch code {
        case "pob", "por": return "pt"
        case "eng": return "en"
        case "spa": return "es"
        case "fre": return "fr"
        case "ger": return "de"
        case "ita": return "it"
        case "rus": return "ru"
        case "jpn": return "ja"
        case "kor": return "ko"
        case "zho": return "zh"
        case "nld": return "nl"
        case "pol": return "pl"
        case "tur": return "tr"
        case "ara": return "ar"
        default: return code
        }
    }

    static func selectPreferred(from subtitles: [StremioSubtitle], preferredLanguage: String?) -> StremioSubtitle? {
        guard let preferred = preferredLanguage else { return nil }
        let stremioCode = mapToStremioCode(preferred)
        return subtitles.first(where: { $0.lang == stremioCode })
    }

    static func availableLanguages(from subtitles: [StremioSubtitle]) -> Set<String> {
        Set(subtitles.map(\.lang))
    }
}

@Observable @MainActor
final class PlayerViewModel: @unchecked Sendable {
    private let streamRepository: any StreamRepository
    private let progressRepository: any ProgressRepository
    private let openSubtitlesClient: OpenSubtitlesClient
    private let mediaItem: MediaItem
    private let episodeId: String?
    private let resolvedImdbId: String?
    private let allStreams: [StreamOption]
    private let startIndex: Int

    var player: AVPlayer?
    var vlcPlayer: VLCMediaPlayer?
    var activePlayerType: ActivePlayer?
    private var vlcDelegate: VLCDelegateAdapter?
    var isPlaying = false
    var isBuffering = false
    var showControls = true
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var isLoading = true
    var errorMessage: String?
    var statusMessage: String?

    var audioTracks: [AudioTrack] = []
    var subtitleTracks: [SubtitleTrack] = []
    var selectedAudioTrack: AudioTrack?
    var selectedSubtitleTrack: SubtitleTrack?
    var showTrackSelection = false
    var tracksDetected = false
    let trackManager = TrackManager()
    private var externalSubtitlesLoaded = false
    private var externalSubtitleTracks: [SubtitleTrack] = []
    private var prefetchedSubtitles: [StremioSubtitle] = []
    private var subtitlePrefetchTask: Task<Void, Never>?

    private var timeObserver: Any?
    private var statusObserver: NSKeyValueObservation?
    private var itemStatusObserver: NSKeyValueObservation?
    private var saveTask: Task<Void, Never>?
    private var hideControlsTask: Task<Void, Never>?

    init(
        streamOption: StreamOption,
        allStreams: [StreamOption] = [],
        mediaItem: MediaItem,
        episodeId: String? = nil,
        preferredLanguage: String? = nil,
        preferredSubtitleLanguage: String? = nil,
        resolvedImdbId: String? = nil,
        openSubtitlesClient: OpenSubtitlesClient = OpenSubtitlesClient(apiKey: "", httpClient: HTTPClient()),
        streamRepository: any StreamRepository,
        progressRepository: any ProgressRepository
    ) {
        self.allStreams = allStreams.isEmpty ? [streamOption] : allStreams
        self.startIndex = self.allStreams.firstIndex(where: { $0.id == streamOption.id }) ?? 0
        self.mediaItem = mediaItem
        self.episodeId = episodeId
        self.resolvedImdbId = resolvedImdbId
        self.openSubtitlesClient = openSubtitlesClient
        self.streamRepository = streamRepository
        self.progressRepository = progressRepository
        if let preferredLanguage {
            trackManager.preferredAudioLanguage = preferredLanguage.lowercased()
        }
        if let preferredSubtitleLanguage {
            trackManager.preferredSubtitleLanguage = preferredSubtitleLanguage.lowercased()
        }
    }

    func setupPlayer() async {
        isLoading = true

        let candidates = buildCandidateList()
        let maxAttempts = min(candidates.count, 20)
        var dmcaCount = 0

        for i in 0..<maxAttempts {
            guard !Task.isCancelled else {
                logger.info("▶️ Task cancelled, stopping stream resolution")
                break
            }

            let option = candidates[i]
            logger.info("▶️ Attempt \(i+1)/\(maxAttempts): \(option.title) hash=\(option.infoHash.prefix(8))...")
            statusMessage = "Trying source \(i+1)/\(maxAttempts)..."

            if i > 0 {
                do {
                    try await Task.sleep(for: .seconds(1.5))
                } catch {
                    logger.info("▶️ Task cancelled during sleep, stopping")
                    break
                }
            }

            do {
                let streamLink = try await streamRepository.resolveStream(option: option)
                let url = streamLink.hlsURL ?? streamLink.directURL
                let fileName = streamLink.fileName
                let ext = (fileName as NSString).pathExtension.lowercased()
                let nativeFormats: Set<String> = ["mp4", "mov", "m4v", "m3u8"]
                let useVLC = !nativeFormats.contains(ext) && streamLink.hlsURL == nil

                logger.info("▶️ Playing URL: \(url.absoluteString) engine=\(useVLC ? "VLC" : "AVPlayer")")
                statusMessage = nil
                configureAudioSession()

                if useVLC {
                    let vlc = VLCMediaPlayer()
                    vlc.scaleFactor = 0
                    let delegate = VLCDelegateAdapter(viewModel: self)
                    self.vlcDelegate = delegate
                    vlc.delegate = delegate
                    let media = VLCMedia(url: streamLink.directURL)
                    media.addOption("--network-caching=3000")
                    media.addOption("--http-user-agent=Mozilla/5.0")
                    vlc.media = media
                    self.vlcPlayer = vlc
                    self.activePlayerType = .vlc(vlc)
                    isLoading = false
                    vlc.play()
                    startSubtitlePrefetch()
                } else {
                    let asset = AVURLAsset(url: url, options: [
                        "AVURLAssetHTTPHeaderFieldsKey": ["User-Agent": "Mozilla/5.0"]
                    ])
                    let playerItem = AVPlayerItem(asset: asset)
                    playerItem.preferredForwardBufferDuration = 30
                    let avPlayer = AVPlayer(playerItem: playerItem)
                    avPlayer.automaticallyWaitsToMinimizeStalling = true
                    self.player = avPlayer
                    self.activePlayerType = .av(avPlayer)
                    isLoading = false
                    avPlayer.play()
                    isPlaying = true
                    addTimeObserver(to: avPlayer)
                    Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .seconds(1))
                        guard let self, !self.tracksDetected else { return }
                        self.tracksDetected = true
                        self.detectTracks()
                    }
                }

                await restorePosition()
                startPeriodicSave()
                scheduleHideControls()
                return
            } catch let error as HTTPError where error.isUnavailable {
                dmcaCount += 1
                logger.warning("▶️ Source \(i+1) DMCA blocked (\(dmcaCount) total), trying next...")
                continue
            } catch let error as HTTPError where error.isRateLimited {
                logger.warning("▶️ Rate limited! Waiting 5s before next attempt...")
                statusMessage = "Rate limited, waiting..."
                do {
                    try await Task.sleep(for: .seconds(5))
                } catch {
                    logger.info("▶️ Task cancelled during rate-limit sleep, stopping")
                    break
                }
                continue
            } catch {
                logger.error("▶️ setupPlayer FAILED: \(error)")
                errorMessage = error.localizedDescription
                isLoading = false
                return
            }
        }

        if dmcaCount == maxAttempts {
            errorMessage = "All sources blocked by copyright. Try a different title."
        } else {
            errorMessage = "Could not find a working source (\(dmcaCount) blocked). Try a different title."
        }
        statusMessage = nil
        isLoading = false
    }

    private func buildCandidateList() -> [StreamOption] {
        guard allStreams.count > 1 else { return allStreams }
        var candidates: [StreamOption] = []
        let selected = allStreams[startIndex]
        candidates.append(selected)
        let rest = allStreams.enumerated()
            .filter { $0.offset != startIndex }
            .map { $0.element }
        candidates.append(contentsOf: rest)
        return candidates
    }

    func togglePlayPause() {
        switch activePlayerType {
        case .av(let player):
            if isPlaying {
                player.pause()
                Task { await saveProgress() }
            } else {
                player.play()
                scheduleHideControls()
            }
            isPlaying.toggle()
        case .vlc(let vlc):
            if isPlaying {
                vlc.pause()
                Task { await saveProgress() }
            } else {
                vlc.play()
                scheduleHideControls()
            }
            isPlaying.toggle()
        case nil:
            break
        }
    }

    func seekForward() {
        seek(by: 10)
    }

    func seekBackward() {
        seek(by: -10)
    }

    func seek(to fraction: Double) {
        guard duration > 0 else { return }
        let targetTime = fraction * duration

        switch activePlayerType {
        case .av(let player):
            let time = CMTime(seconds: targetTime, preferredTimescale: 600)
            player.seek(to: time)
        case .vlc(let vlc):
            vlc.position = Float(fraction)
        case nil:
            break
        }
        currentTime = targetTime
    }

    func toggleControls() {
        showControls.toggle()
        if showControls {
            scheduleHideControls()
        }
    }

    func onDisappear() {
        Task { await saveProgress() }
        cleanup()
    }

    func onPause() {
        Task { await saveProgress() }
    }

    func onVLCDrawableReady() {
        logger.info("▶️ VLC drawable ready")
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, !self.tracksDetected else { return }
            logger.info("▶️ Fallback: triggering track detection after 3s")
            self.tracksDetected = true
            self.detectTracks()
        }
    }

    func detectTracks() {
        switch activePlayerType {
        case .vlc(let vlc):
            let rawAudioNames = (vlc.audioTrackNames as? [String]) ?? []
            let rawAudioIndexes = (vlc.audioTrackIndexes as? [NSNumber])?.map(\.intValue) ?? []
            logger.info("▶️ detectTracks VLC raw: audioNames=\(rawAudioNames) audioIndexes=\(rawAudioIndexes)")
            audioTracks = trackManager.availableAudioTracks(for: vlc)
            subtitleTracks = trackManager.availableSubtitleTracks(for: vlc)
            if !externalSubtitleTracks.isEmpty {
                let embeddedEnd = subtitleTracks.count - externalSubtitleTracks.count
                if embeddedEnd >= 0 && subtitleTracks.count > embeddedEnd {
                    for i in embeddedEnd..<subtitleTracks.count {
                        let extIdx = i - embeddedEnd
                        if extIdx < externalSubtitleTracks.count {
                            subtitleTracks[i] = SubtitleTrack(
                                index: subtitleTracks[i].index,
                                name: externalSubtitleTracks[extIdx].name,
                                languageCode: externalSubtitleTracks[extIdx].languageCode,
                                codec: "srt"
                            )
                        }
                    }
                }
            }
            logger.info("▶️ detectTracks VLC: \(self.audioTracks.count) audio, \(self.subtitleTracks.count) subtitle")
            for track in audioTracks {
                logger.info("▶️   audio: idx=\(track.index) name=\(track.name) lang=\(track.languageCode ?? "nil")")
            }
            for track in subtitleTracks {
                logger.info("▶️   subtitle: idx=\(track.index) name=\(track.name) lang=\(track.languageCode ?? "nil") codec=\(track.codec ?? "unknown") bitmap=\(track.isBitmap)")
            }
            if audioTracks.isEmpty && subtitleTracks.isEmpty {
                scheduleTrackRetry()
                return
            }
            if let currentAudio = audioTracks.first(where: { $0.index == Int(vlc.currentAudioTrackIndex) }) {
                selectedAudioTrack = currentAudio
            } else {
                selectedAudioTrack = audioTracks.first
            }
            let currentSubIdx = Int(vlc.currentVideoSubTitleIndex)
            if currentSubIdx < 0 {
                selectedSubtitleTrack = nil
            } else {
                selectedSubtitleTrack = subtitleTracks.first(where: { $0.index == currentSubIdx })
            }
            applyPreferredTracks()
            Task { [weak self] in
                await self?.fetchExternalSubtitlesIfNeeded()
            }
        case .av:
            Task {
                audioTracks = await trackManager.availableAudioTracks(for: player?.currentItem)
                subtitleTracks = await trackManager.availableSubtitleTracks(for: player?.currentItem)
                logger.info("▶️ detectTracks AV: \(self.audioTracks.count) audio, \(self.subtitleTracks.count) subtitle")
                selectedAudioTrack = audioTracks.first
                selectedSubtitleTrack = nil
                applyPreferredTracks()
                await fetchExternalSubtitlesIfNeeded()
            }
        case nil:
            break
        }
    }

    private var trackRetryCount = 0
    private var trackRetryTask: Task<Void, Never>?

    private func scheduleTrackRetry() {
        guard trackRetryCount < 10 else {
            logger.info("▶️ Track retry exhausted after 10 attempts")
            return
        }
        trackRetryCount += 1
        let attempt = trackRetryCount
        let delay = attempt <= 3 ? 1.0 : 2.0
        logger.info("▶️ Scheduling track retry #\(attempt) in \(delay)s")
        trackRetryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard let self, !Task.isCancelled else { return }
            self.tracksDetected = false
            self.detectTracks()
        }
    }

    private func applyPreferredTracks() {
        if let preferred = trackManager.bestAudioTrack(from: audioTracks),
           preferred != selectedAudioTrack {
            selectAudioTrack(preferred)
        }
        if selectedSubtitleTrack == nil,
           let preferred = trackManager.bestSubtitleTrack(from: subtitleTracks) {
            selectSubtitleTrack(preferred)
        }
    }

    private func startSubtitlePrefetch() {
        let imdbId = resolvedImdbId ?? mediaItem.imdbId
        guard imdbId.hasPrefix("tt") else {
            logger.info("🔤 No IMDB ID available, skipping subtitle prefetch")
            return
        }

        subtitlePrefetchTask = Task { [weak self] in
            guard let self else { return }
            var subtitleId = imdbId
            if let episodeId = self.episodeId {
                let pattern = /S(\d+)E(\d+)/
                if let match = episodeId.firstMatch(of: pattern) {
                    subtitleId = "\(imdbId):\(match.1):\(match.2)"
                }
            }

            let mediaType = self.mediaItem.isMovie ? "movie" : "series"
            let urlString = "https://opensubtitles-v3.strem.io/subtitles/\(mediaType)/\(subtitleId).json"
            guard let url = URL(string: urlString) else { return }

            do {
                logger.info("🔤 Prefetching subtitle metadata: \(urlString)")
                let (data, _) = try await URLSession.shared.data(from: url)
                let response = try JSONDecoder().decode(StremioSubtitleResponse.self, from: data)
                logger.info("🔤 Prefetched \(response.subtitles.count) subtitles available")
                self.prefetchedSubtitles = response.subtitles
            } catch {
                logger.error("🔤 Subtitle prefetch failed: \(error.localizedDescription)")
            }
        }
    }

    private func fetchExternalSubtitlesIfNeeded() async {
        guard !externalSubtitlesLoaded else { return }
        externalSubtitlesLoaded = true

        // Await the prefetch task — it started in parallel with VLC buffering, so it's likely already done
        await subtitlePrefetchTask?.value

        let subtitles = prefetchedSubtitles
        guard !subtitles.isEmpty else {
            logger.info("🔤 No prefetched subtitles available, skipping external subtitle setup")
            return
        }

        guard let vlc = vlcPlayer else {
            logger.info("🔤 VLC player not available, cannot load external subtitles")
            return
        }

        let embeddedCount = subtitleTracks.count
        let preferredLang = trackManager.preferredSubtitleLanguage

        // Load ONLY the preferred language via addPlaybackSlave
        var loadedPreferred: StremioSubtitle? = nil
        if let preferred = SubtitlePrefetcher.selectPreferred(from: subtitles, preferredLanguage: preferredLang),
           let subtitleURL = URL(string: preferred.url) {
            let name = SubtitlePrefetcher.languageName(for: preferred.lang)
            logger.info("🔤 Loading preferred [\(name)]: \(subtitleURL.lastPathComponent)")
            vlc.addPlaybackSlave(subtitleURL, type: .subtitle, enforce: true)
            loadedPreferred = preferred
        }

        // Brief wait only for the single loaded subtitle to register
        if loadedPreferred != nil {
            try? await Task.sleep(for: .milliseconds(500))
        }

        // Build SubtitleTrack entries for ALL available languages so the UI shows them
        let availableLangs = SubtitlePrefetcher.availableLanguages(from: subtitles)
        var externalTracks: [SubtitleTrack] = []

        // First: resolve the preferred track's actual VLC index if it was loaded
        let vlcTracksAfterLoad = trackManager.availableSubtitleTracks(for: vlc)
        if let loaded = loadedPreferred, vlcTracksAfterLoad.count > embeddedCount {
            let vlcExternal = vlcTracksAfterLoad[embeddedCount...]
            for (offset, vlcTrack) in vlcExternal.enumerated() {
                let name = SubtitlePrefetcher.languageName(for: loaded.lang)
                let track = SubtitleTrack(
                    index: vlcTrack.index,
                    name: "\(name) (OpenSub)",
                    languageCode: SubtitlePrefetcher.stremioToISO(loaded.lang),
                    codec: "srt",
                    isExternal: false,
                    externalURL: nil
                )
                externalTracks.append(track)
                logger.info("🔤 Registered loaded track [\(name)] at VLC index \(vlcTrack.index) (offset \(offset))")
            }
        }

        // Remaining: lazy tracks for all other available languages
        let baseIndex = (vlcTracksAfterLoad.last?.index ?? (subtitleTracks.last?.index ?? 99)) + 1
        var lazyIndex = baseIndex
        let commonLangs = ["pob", "eng", "spa", "fre", "ger", "ita", "por", "rus", "jpn", "kor", "tur", "ara", "nld", "pol"]
        let alreadyLoaded = Set(externalTracks.compactMap { $0.languageCode })
        for lang in commonLangs where availableLangs.contains(lang) {
            let isoCode = SubtitlePrefetcher.stremioToISO(lang)
            guard !alreadyLoaded.contains(isoCode) else { continue }
            guard let sub = subtitles.first(where: { $0.lang == lang }) else { continue }
            let name = SubtitlePrefetcher.languageName(for: lang)
            let track = SubtitleTrack(
                index: lazyIndex,
                name: "\(name) (OpenSub)",
                languageCode: isoCode,
                codec: "srt",
                isExternal: true,
                externalURL: sub.url
            )
            externalTracks.append(track)
            lazyIndex += 1
            logger.info("🔤 Registered lazy track [\(name)] at placeholder index \(track.index)")
        }

        externalSubtitleTracks = externalTracks
        subtitleTracks = vlcTracksAfterLoad + externalTracks.filter { ext in
            !vlcTracksAfterLoad.contains(where: { $0.index == ext.index })
        }
        logger.info("🔤 Total subtitle tracks now: \(self.subtitleTracks.count) (\(externalTracks.count) external)")
    }

    private func mapToStremioLanguageCode(_ code: String) -> String {
        switch code.lowercased() {
        case "pt", "por": return "pob"
        case "en", "eng": return "eng"
        case "es", "spa": return "spa"
        case "fr", "fra", "fre": return "fre"
        case "de", "deu", "ger": return "ger"
        case "it", "ita": return "ita"
        case "ru", "rus": return "rus"
        case "ja", "jpn": return "jpn"
        case "ko", "kor": return "kor"
        case "zh", "zho", "chi": return "zho"
        case "nl", "nld", "dut": return "nld"
        case "pl", "pol": return "pol"
        case "tr", "tur": return "tur"
        default: return code.lowercased()
        }
    }

    private func stremioLanguageName(_ code: String) -> String {
        switch code {
        case "pob": return "Português (BR)"
        case "por": return "Português"
        case "eng": return "English"
        case "spa": return "Español"
        case "fre": return "Français"
        case "ger": return "Deutsch"
        case "ita": return "Italiano"
        case "rus": return "Русский"
        case "jpn": return "日本語"
        case "kor": return "한국어"
        case "zho": return "中文"
        case "nld": return "Nederlands"
        case "pol": return "Polski"
        case "tur": return "Türkçe"
        case "ara": return "العربية"
        case "dan": return "Dansk"
        case "swe": return "Svenska"
        case "nor": return "Norsk"
        case "fin": return "Suomi"
        case "ron": return "Română"
        case "hrv": return "Hrvatski"
        case "cze": return "Čeština"
        case "ind": return "Indonesia"
        case "vie": return "Tiếng Việt"
        case "tha": return "ไทย"
        case "heb": return "עברית"
        default: return code.uppercased()
        }
    }

    private func stremioToISO(_ code: String) -> String {
        switch code {
        case "pob": return "pt"
        case "por": return "pt"
        case "eng": return "en"
        case "spa": return "es"
        case "fre": return "fr"
        case "ger": return "de"
        case "ita": return "it"
        case "rus": return "ru"
        case "jpn": return "ja"
        case "kor": return "ko"
        case "zho": return "zh"
        case "nld": return "nl"
        case "pol": return "pl"
        case "tur": return "tr"
        case "ara": return "ar"
        default: return code
        }
    }

    func selectAudioTrack(_ track: AudioTrack) {
        selectedAudioTrack = track
        if let code = track.languageCode {
            trackManager.preferredAudioLanguage = code
        }
        switch activePlayerType {
        case .vlc(let vlc):
            trackManager.selectAudioTrack(track, on: vlc)
        case .av:
            guard let item = player?.currentItem else { return }
            Task { await trackManager.selectAudioTrack(track, on: item) }
        case nil:
            break
        }
    }

    func selectSubtitleTrack(_ track: SubtitleTrack?) {
        // On-demand lazy load: if this is an unloaded external track, fetch and load it first
        if let track, track.isExternal, let externalURL = track.externalURL,
           let subtitleURL = URL(string: externalURL),
           case .vlc(let vlc) = activePlayerType {
            selectedSubtitleTrack = track
            if let code = track.languageCode {
                trackManager.preferredSubtitleLanguage = code
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                let embeddedCount = self.subtitleTracks.filter { !$0.isExternal }.count
                logger.info("🔤 Lazy-loading external subtitle on demand: \(subtitleURL.lastPathComponent)")
                vlc.addPlaybackSlave(subtitleURL, type: .subtitle, enforce: true)
                try? await Task.sleep(for: .milliseconds(500))
                let vlcTracks = self.trackManager.availableSubtitleTracks(for: vlc)
                // Find the newly added VLC track index
                if vlcTracks.count > embeddedCount {
                    let newVLCTrack = vlcTracks[vlcTracks.count - 1]
                    let resolved = SubtitleTrack(
                        index: newVLCTrack.index,
                        name: track.name,
                        languageCode: track.languageCode,
                        codec: "srt",
                        isExternal: false,
                        externalURL: nil
                    )
                    // Replace the lazy placeholder with the resolved track
                    if let placeholderIdx = self.subtitleTracks.firstIndex(where: { $0.index == track.index }) {
                        self.subtitleTracks[placeholderIdx] = resolved
                    }
                    if let extIdx = self.externalSubtitleTracks.firstIndex(where: { $0.index == track.index }) {
                        self.externalSubtitleTracks[extIdx] = resolved
                    }
                    self.selectedSubtitleTrack = resolved
                    self.trackManager.selectSubtitleTrack(resolved, on: vlc)
                    logger.info("🔤 Lazy-loaded and selected [\(track.name)] at VLC index \(newVLCTrack.index)")
                }
            }
            return
        }

        selectedSubtitleTrack = track
        if let track, let code = track.languageCode {
            trackManager.preferredSubtitleLanguage = code
        } else if track == nil {
            trackManager.preferredSubtitleLanguage = nil
        }
        switch activePlayerType {
        case .vlc(let vlc):
            if let track {
                trackManager.selectSubtitleTrack(track, on: vlc)
            } else {
                trackManager.disableSubtitles(on: vlc)
            }
        case .av:
            guard let item = player?.currentItem else { return }
            Task {
                if let track {
                    await trackManager.selectSubtitleTrack(track, on: item)
                } else {
                    await trackManager.disableSubtitles(on: item)
                }
            }
        case nil:
            break
        }
    }

    func incrementSubtitleDelay() {
        trackManager.incrementSubtitleDelay()
        if case .vlc(let vlc) = activePlayerType {
            trackManager.applySubtitleDelay(to: vlc)
        }
    }

    func decrementSubtitleDelay() {
        trackManager.decrementSubtitleDelay()
        if case .vlc(let vlc) = activePlayerType {
            trackManager.applySubtitleDelay(to: vlc)
        }
    }

    func resetSubtitleDelay() {
        trackManager.resetSubtitleDelay()
        if case .vlc(let vlc) = activePlayerType {
            trackManager.applySubtitleDelay(to: vlc)
        }
    }

    var subtitleDelayFormatted: String {
        let ms = trackManager.subtitleDelay
        if ms == 0 { return "0s" }
        let seconds = Double(ms) / 1000.0
        return String(format: "%+.1fs", seconds)
    }

    var hasTrackOptions: Bool {
        !audioTracks.isEmpty || !subtitleTracks.isEmpty
    }

    // MARK: - Private

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .moviePlayback)
            try session.setActive(true)
        } catch {
            logger.error("▶️ Audio session setup failed: \(error)")
        }
    }

    private func seek(by seconds: Double) {
        let target = currentTime + seconds
        let clamped = max(0, min(target, duration))

        switch activePlayerType {
        case .av(let player):
            let time = CMTime(seconds: clamped, preferredTimescale: 600)
            player.seek(to: time)
        case .vlc(let vlc):
            if duration > 0 {
                vlc.position = Float(clamped / duration)
            }
        case nil:
            break
        }
        currentTime = clamped
    }

    private func observePlayerStatus(_ player: AVPlayer) {
        statusObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                switch player.timeControlStatus {
                case .playing:
                    self.isBuffering = false
                    logger.info("▶️ Player: playing")
                case .waitingToPlayAtSpecifiedRate:
                    self.isBuffering = true
                    let reason = player.reasonForWaitingToPlay?.rawValue ?? "unknown"
                    logger.info("▶️ Player: buffering (reason=\(reason))")
                case .paused:
                    self.isBuffering = false
                @unknown default:
                    break
                }
            }
        }

        if let item = player.currentItem {
            itemStatusObserver = item.observe(\.status, options: [.new]) { [weak self] item, _ in
                Task { @MainActor in
                    guard let self else { return }
                    switch item.status {
                    case .readyToPlay:
                        let tracks = item.tracks.map { "\($0.assetTrack?.mediaType.rawValue ?? "?")" }
                        logger.info("▶️ Item ready. Tracks: \(tracks)")
                    case .failed:
                        let err = item.error?.localizedDescription ?? "unknown"
                        logger.error("▶️ Item FAILED: \(err)")
                        self.errorMessage = err
                    default:
                        break
                    }
                }
            }
        }
    }

    private func addTimeObserver(to player: AVPlayer) {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = time.seconds
                if let item = player.currentItem {
                    let dur = item.duration.seconds
                    if dur.isFinite && dur > 0 {
                        self.duration = dur
                    }
                }
            }
        }
    }

    private func startPeriodicSave() {
        saveTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                if !Task.isCancelled {
                    await saveProgress()
                }
            }
        }
    }

    private func scheduleHideControls() {
        hideControlsTask?.cancel()
        hideControlsTask = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled && isPlaying {
                showControls = false
            }
        }
    }

    private func restorePosition() async {
        guard let progress = await progressRepository.get(mediaId: mediaItem.id, episodeId: episodeId) else { return }
        currentTime = progress.currentTime

        switch activePlayerType {
        case .av(let player):
            let time = CMTime(seconds: progress.currentTime, preferredTimescale: 600)
            await player.seek(to: time)
        case .vlc(let vlc):
            if progress.duration > 0 {
                vlc.position = Float(progress.currentTime / progress.duration)
            }
        case nil:
            break
        }
    }

    private func saveProgress() async {
        guard duration > 0, currentTime > 0 else { return }

        let progress = WatchProgress(
            id: progressId,
            mediaItem: mediaItem,
            currentTime: currentTime,
            duration: duration,
            lastWatched: .now,
            episodeId: episodeId
        )

        if progress.isFinished {
            await progressRepository.markFinished(mediaId: mediaItem.id, episodeId: episodeId)
        } else {
            await progressRepository.save(progress: progress)
        }
    }

    private var progressId: String {
        if let episodeId {
            return "\(mediaItem.id)_\(episodeId)"
        }
        return mediaItem.id
    }

    private func cleanup() {
        saveTask?.cancel()
        hideControlsTask?.cancel()
        trackRetryTask?.cancel()
        subtitlePrefetchTask?.cancel()
        statusObserver?.invalidate()
        statusObserver = nil
        itemStatusObserver?.invalidate()
        itemStatusObserver = nil

        switch activePlayerType {
        case .av(let player):
            if let timeObserver {
                player.removeTimeObserver(timeObserver)
            }
            player.pause()
        case .vlc(let vlc):
            vlc.stop()
            vlc.delegate = nil
            vlc.drawable = nil
        case nil:
            break
        }

        timeObserver = nil
        player = nil
        vlcPlayer = nil
        vlcDelegate = nil
        activePlayerType = nil
    }

    var progressFraction: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }

    var currentTimeFormatted: String {
        formatTime(currentTime)
    }

    var durationFormatted: String {
        formatTime(duration)
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        let secs = Int(seconds) % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}

final class VLCDelegateAdapter: NSObject, VLCMediaPlayerDelegate, @unchecked Sendable {
    private weak var viewModel: PlayerViewModel?

    init(viewModel: PlayerViewModel) {
        self.viewModel = viewModel
    }

    func mediaPlayerStateChanged(_ aNotification: Notification) {
        let vm = viewModel
        Task { @MainActor in
            guard let vm, let vlc = vm.vlcPlayer else { return }
            switch vlc.state {
            case .playing:
                vm.isBuffering = false
                vm.isPlaying = true
                vm.isLoading = false
                if !vm.tracksDetected {
                    vm.tracksDetected = true
                    vm.detectTracks()
                }
            case .buffering:
                if !vm.isPlaying {
                    vm.isBuffering = true
                }
            case .paused:
                vm.isPlaying = false
                vm.isBuffering = false
            case .ended:
                vm.isPlaying = false
            case .error:
                vm.errorMessage = "VLC playback error"
            case .stopped, .opening, .esAdded:
                break
            @unknown default:
                break
            }
        }
    }

    func mediaPlayerTimeChanged(_ aNotification: Notification) {
        let vm = viewModel
        Task { @MainActor in
            guard let vm, let vlc = vm.vlcPlayer else { return }
            let timeMs = Double(vlc.time.intValue)
            vm.currentTime = timeMs / 1000.0
            if let lengthMs = vlc.media?.length.intValue, lengthMs > 0 {
                vm.duration = Double(lengthMs) / 1000.0
            }
            if !vm.isPlaying {
                vm.isPlaying = true
                vm.isBuffering = false
                vm.isLoading = false
            }
            if !vm.tracksDetected {
                vm.tracksDetected = true
                vm.detectTracks()
            }
        }
    }
}
