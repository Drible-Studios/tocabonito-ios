import AVFoundation
import MobileVLCKit
import os

private let logger = Logger(subsystem: "com.debridflix", category: "TrackManager")

@Observable @MainActor
final class TrackManager {
    private(set) var subtitleDelay: Int = 0

    private static let delayStep = 500
    private static let maxDelay = 10000

    private static let preferredAudioLanguageKey = "debridflix_preferred_audio_language"
    private static let preferredSubtitleLanguageKey = "debridflix_preferred_subtitle_language"

    var preferredAudioLanguage: String? {
        get { UserDefaults.standard.string(forKey: Self.preferredAudioLanguageKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.preferredAudioLanguageKey) }
    }

    var preferredSubtitleLanguage: String? {
        get { UserDefaults.standard.string(forKey: Self.preferredSubtitleLanguageKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.preferredSubtitleLanguageKey) }
    }

    func bestAudioTrack(from tracks: [AudioTrack]) -> AudioTrack? {
        guard let preferred = preferredAudioLanguage else { return tracks.first }
        return tracks.first(where: { $0.languageCode == preferred }) ?? tracks.first
    }

    func bestSubtitleTrack(from tracks: [SubtitleTrack]) -> SubtitleTrack? {
        guard let preferred = preferredSubtitleLanguage else { return nil }
        let matching = tracks.filter { $0.languageCode == preferred }
        guard !matching.isEmpty else { return nil }
        // Prefer text-based subtitles over bitmap (PGS) for better iOS compatibility
        return matching.first(where: { !$0.isBitmap }) ?? matching.first
    }

    // MARK: - VLC Track Detection

    func availableAudioTracks(for vlcPlayer: VLCMediaPlayer?) -> [AudioTrack] {
        guard let vlc = vlcPlayer else { return [] }
        let names = (vlc.audioTrackNames as? [String]) ?? []
        let indexes = (vlc.audioTrackIndexes as? [NSNumber])?.map(\.intValue) ?? []
        return Self.parseVLCAudioTracks(names: names, indexes: indexes)
    }

    func availableSubtitleTracks(for vlcPlayer: VLCMediaPlayer?) -> [SubtitleTrack] {
        guard let vlc = vlcPlayer else { return [] }
        let names = (vlc.videoSubTitlesNames as? [String]) ?? []
        let indexes = (vlc.videoSubTitlesIndexes as? [NSNumber])?.map(\.intValue) ?? []
        let codecMap = Self.subtitleCodecMap(from: vlc)
        return Self.parseVLCSubtitleTracks(names: names, indexes: indexes, codecMap: codecMap)
    }

    // MARK: - AVPlayer Track Detection

    func availableAudioTracks(for playerItem: AVPlayerItem?) async -> [AudioTrack] {
        guard let item = playerItem else { return [] }
        do {
            let group = try await item.asset.loadMediaSelectionGroup(for: .audible)
            guard let group else { return [] }
            return group.options.enumerated().map { idx, option in
                AudioTrack(
                    index: idx,
                    name: option.displayName,
                    languageCode: option.locale?.language.languageCode?.identifier
                )
            }
        } catch {
            logger.error("Failed to load audio selection group: \(error)")
            return []
        }
    }

    func availableSubtitleTracks(for playerItem: AVPlayerItem?) async -> [SubtitleTrack] {
        guard let item = playerItem else { return [] }
        do {
            let group = try await item.asset.loadMediaSelectionGroup(for: .legible)
            guard let group else { return [] }
            return group.options.enumerated().map { idx, option in
                SubtitleTrack(
                    index: idx,
                    name: option.displayName,
                    languageCode: option.locale?.language.languageCode?.identifier
                )
            }
        } catch {
            logger.error("Failed to load subtitle selection group: \(error)")
            return []
        }
    }

    // MARK: - VLC Track Switching

    func selectAudioTrack(_ track: AudioTrack, on vlcPlayer: VLCMediaPlayer) {
        vlcPlayer.currentAudioTrackIndex = Int32(track.index)
        logger.info("Selected VLC audio track: \(track.name) (index=\(track.index))")
    }

    func selectSubtitleTrack(_ track: SubtitleTrack, on vlcPlayer: VLCMediaPlayer) {
        vlcPlayer.currentVideoSubTitleIndex = Int32(track.index)
        logger.info("Selected VLC subtitle track: \(track.name) (index=\(track.index))")
    }

    func disableSubtitles(on vlcPlayer: VLCMediaPlayer) {
        vlcPlayer.currentVideoSubTitleIndex = -1
        logger.info("Disabled VLC subtitles")
    }

    // MARK: - AVPlayer Track Switching

    func selectAudioTrack(_ track: AudioTrack, on playerItem: AVPlayerItem) async {
        do {
            let group = try await playerItem.asset.loadMediaSelectionGroup(for: .audible)
            guard let group, track.index < group.options.count else { return }
            playerItem.select(group.options[track.index], in: group)
            logger.info("Selected AVPlayer audio track: \(track.name)")
        } catch {
            logger.error("Failed to select audio track: \(error)")
        }
    }

    func selectSubtitleTrack(_ track: SubtitleTrack, on playerItem: AVPlayerItem) async {
        do {
            let group = try await playerItem.asset.loadMediaSelectionGroup(for: .legible)
            guard let group, track.index < group.options.count else { return }
            playerItem.select(group.options[track.index], in: group)
            logger.info("Selected AVPlayer subtitle track: \(track.name)")
        } catch {
            logger.error("Failed to select subtitle track: \(error)")
        }
    }

    func disableSubtitles(on playerItem: AVPlayerItem) async {
        do {
            let group = try await playerItem.asset.loadMediaSelectionGroup(for: .legible)
            guard let group else { return }
            playerItem.select(nil, in: group)
            logger.info("Disabled AVPlayer subtitles")
        } catch {
            logger.error("Failed to disable subtitles: \(error)")
        }
    }

    // MARK: - Subtitle Delay

    func incrementSubtitleDelay() {
        subtitleDelay = min(subtitleDelay + Self.delayStep, Self.maxDelay)
    }

    func decrementSubtitleDelay() {
        subtitleDelay = max(subtitleDelay - Self.delayStep, -Self.maxDelay)
    }

    func resetSubtitleDelay() {
        subtitleDelay = 0
    }

    func applySubtitleDelay(to vlcPlayer: VLCMediaPlayer) {
        vlcPlayer.currentVideoSubTitleDelay = subtitleDelay * 1000
        logger.info("Applied subtitle delay: \(self.subtitleDelay)ms")
    }

    // MARK: - Parsing Helpers (nonisolated static, testable without VLC instance)

    nonisolated static func parseVLCAudioTracks(names: [String], indexes: [Int]) -> [AudioTrack] {
        let count = min(names.count, indexes.count)
        guard count > 0 else { return [] }
        var tracks: [AudioTrack] = []
        for i in 0..<count {
            guard indexes[i] >= 0 else { continue }
            tracks.append(AudioTrack(
                index: indexes[i],
                name: names[i],
                languageCode: extractLanguageCode(from: names[i])
            ))
        }
        return tracks
    }

    nonisolated static func parseVLCSubtitleTracks(names: [String], indexes: [Int], codecMap: [Int: String] = [:]) -> [SubtitleTrack] {
        let count = min(names.count, indexes.count)
        guard count > 0 else { return [] }
        var tracks: [SubtitleTrack] = []
        for i in 0..<count {
            guard indexes[i] >= 0 else { continue }
            tracks.append(SubtitleTrack(
                index: indexes[i],
                name: names[i],
                languageCode: extractLanguageCode(from: names[i]),
                codec: codecMap[indexes[i]]
            ))
        }
        return tracks
    }

    nonisolated static func subtitleCodecMap(from vlcPlayer: VLCMediaPlayer) -> [Int: String] {
        guard let tracksInfo = vlcPlayer.media?.tracksInformation as? [[String: Any]] else { return [:] }
        var map: [Int: String] = [:]
        for info in tracksInfo {
            guard let type = info["type"] as? String, type == "text" else { continue }
            if let trackId = info["id"] as? Int, let codec = info["codec"] as? String {
                map[trackId] = codec
                logger.info("▶️ subtitle codec: id=\(trackId) codec=\(codec)")
            }
        }
        return map
    }

    nonisolated static func extractLanguageCode(from name: String) -> String? {
        let baseName = name.components(separatedBy: CharacterSet(charactersIn: "([")).first?.trimmingCharacters(in: .whitespaces).lowercased() ?? name.lowercased()

        let languageMap: [String: String] = [
            "english": "en", "french": "fr", "francais": "fr", "français": "fr",
            "spanish": "es", "español": "es", "portuguese": "pt", "português": "pt",
            "brazilian": "pt", "brazilian portuguese": "pt",
            "german": "de", "deutsch": "de", "italian": "it", "italiano": "it",
            "japanese": "ja", "korean": "ko", "chinese": "zh",
            "russian": "ru", "dutch": "nl", "polish": "pl", "turkish": "tr",
            "arabic": "ar", "hindi": "hi", "swedish": "sv", "norwegian": "no",
            "danish": "da", "finnish": "fi", "greek": "el", "romanian": "ro",
            "hungarian": "hu", "czech": "cs", "thai": "th", "vietnamese": "vi",
        ]

        if let code = languageMap[baseName] { return code }

        let knownCodes: Set<String> = [
            "en", "fr", "es", "pt", "de", "it", "ja", "ko", "zh", "ru",
            "nl", "pl", "tr", "ar", "hi", "sv", "no", "da", "fi", "el",
            "ro", "hu", "cs", "th", "vi"
        ]
        if knownCodes.contains(baseName) { return baseName }

        let words = name.lowercased().components(separatedBy: .alphanumerics.inverted).filter { !$0.isEmpty }
        for word in words {
            if let code = languageMap[word] { return code }
            if knownCodes.contains(word) { return word }
        }

        return nil
    }
}
