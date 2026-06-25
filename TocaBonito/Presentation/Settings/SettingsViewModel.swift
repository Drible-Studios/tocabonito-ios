import SwiftUI
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "SettingsViewModel")

@Observable @MainActor
final class SettingsViewModel {

    // MARK: - UserDefaults Keys

    static let tmdbApiKeyKey = "tocabonito_tmdb_api_key"
    static let realDebridApiKeyKey = "tocabonito_realdebrid_api_key"
    static let openSubtitlesApiKeyKey = "tocabonito_opensubtitles_api_key"
    static let openSubtitlesUsernameKey = "tocabonito_opensubtitles_username"
    static let openSubtitlesPasswordKey = "tocabonito_opensubtitles_password"
    static let preferredAudioLanguageKey = "tocabonito_preferred_audio_language"
    static let preferredSubtitleLanguageKey = "tocabonito_preferred_subtitle_language"
    static let autoPlayNextEpisodeKey = "tocabonito_autoplay_next_episode"
    static let downloadPreferredQualityKey = "tocabonito_download_preferred_quality"
    static let allowCellularDownloadsKey = "tocabonito_download_cellular"
    static let largeDownloadWarningBytesKey = "tocabonito_download_size_warning"
    static let preferredCodecKey = "tocabonito_preferred_codec"
    static let preferredSourceKey = "tocabonito_preferred_source"
    static let boostPortugueseAudioKey = "tocabonito_boost_pt_audio"
    static let cloudSyncEnabledKey = "tocabonito_cloud_sync_enabled"

    // MARK: - API Key Properties

    var tmdbApiKey: String
    var realDebridApiKey: String
    var openSubtitlesApiKey: String
    var openSubtitlesUsername: String
    var openSubtitlesPassword: String

    // MARK: - Playback Preferences

    var preferredAudioLanguage: String?
    var preferredSubtitleLanguage: String?
    var autoPlayNextEpisode: Bool

    // MARK: - Download Preferences

    var downloadPreferredQuality: String
    var allowCellularDownloads: Bool
    var largeDownloadWarningBytes: Int64

    // MARK: - Stream Preferences

    var preferredCodec: String?
    var preferredSource: String?
    var boostPortugueseAudio: Bool

    // MARK: - Account Properties

    var accountUsername: String?
    var accountEmail: String?
    var accountType: String?
    var accountExpiration: String?
    var isLoadingAccount: Bool = false
    var accountError: String?

    // MARK: - Validation

    var isValidating = false
    var validationResult: ValidationResult?

    // MARK: - Cache

    var cacheSize: String = "0.0 MB"

    // MARK: - Cloud & Data

    var cloudSyncEnabled: Bool
    var isExporting = false
    var isImporting = false
    var importResult: String?

    // MARK: - Enums

    enum ValidationResult: Equatable {
        case success(String)
        case failure(String)
    }

    // MARK: - Static Data

    static let audioLanguages: [(code: String, name: String)] = [
        ("pt", "Português"),
        ("en", "English"),
        ("es", "Español"),
        ("ja", "日本語"),
        ("ko", "한국어"),
        ("fr", "Français"),
        ("de", "Deutsch"),
        ("it", "Italiano")
    ]

    static let subtitleLanguages: [(code: String, name: String)] = [
        ("pt", "Português"),
        ("pob", "Português (Brasil)"),
        ("en", "English"),
        ("es", "Español"),
        ("ja", "日本語"),
        ("ko", "한국어"),
        ("fr", "Français"),
        ("de", "Deutsch")
    ]

    static let qualityOptions: [String] = ["4K", "1080p", "720p"]

    static let codecOptions: [String] = ["H265", "H264", "AV1"]

    static let sourceOptions: [String] = ["BluRay", "WEB-DL", "WEBRip"]

    static let sizeWarningOptions: [(label: String, bytes: Int64)] = [
        ("5 GB", 5_368_709_120),
        ("10 GB", 10_737_418_240),
        ("20 GB", 21_474_836_480),
        ("Never", 0)
    ]

    // MARK: - Init

    init() {
        let ud = UserDefaults.standard

        self.tmdbApiKey = ud.string(forKey: Self.tmdbApiKeyKey) ?? ""
        self.realDebridApiKey = ud.string(forKey: Self.realDebridApiKeyKey) ?? ""
        self.openSubtitlesApiKey = ud.string(forKey: Self.openSubtitlesApiKeyKey) ?? ""
        self.openSubtitlesUsername = ud.string(forKey: Self.openSubtitlesUsernameKey) ?? ""
        self.openSubtitlesPassword = ud.string(forKey: Self.openSubtitlesPasswordKey) ?? ""

        self.preferredAudioLanguage = ud.string(forKey: Self.preferredAudioLanguageKey)
        self.preferredSubtitleLanguage = ud.string(forKey: Self.preferredSubtitleLanguageKey)
        self.autoPlayNextEpisode = ud.object(forKey: Self.autoPlayNextEpisodeKey) != nil
            ? ud.bool(forKey: Self.autoPlayNextEpisodeKey)
            : true

        self.downloadPreferredQuality = ud.string(forKey: Self.downloadPreferredQualityKey) ?? "1080p"
        self.allowCellularDownloads = ud.bool(forKey: Self.allowCellularDownloadsKey)
        let savedBytes = ud.object(forKey: Self.largeDownloadWarningBytesKey)
        self.largeDownloadWarningBytes = savedBytes != nil
            ? Int64(ud.integer(forKey: Self.largeDownloadWarningBytesKey))
            : 5_368_709_120

        self.preferredCodec = ud.string(forKey: Self.preferredCodecKey)
        self.preferredSource = ud.string(forKey: Self.preferredSourceKey)
        self.boostPortugueseAudio = ud.object(forKey: Self.boostPortugueseAudioKey) != nil
            ? ud.bool(forKey: Self.boostPortugueseAudioKey)
            : true

        self.cloudSyncEnabled = ud.bool(forKey: Self.cloudSyncEnabledKey)
    }

    // MARK: - Methods

    func saveKeys() {
        let ud = UserDefaults.standard
        ud.set(tmdbApiKey, forKey: Self.tmdbApiKeyKey)
        ud.set(realDebridApiKey, forKey: Self.realDebridApiKeyKey)
        ud.set(openSubtitlesApiKey, forKey: Self.openSubtitlesApiKeyKey)
        ud.set(openSubtitlesUsername, forKey: Self.openSubtitlesUsernameKey)
        ud.set(openSubtitlesPassword, forKey: Self.openSubtitlesPasswordKey)
        logger.info("API keys saved")
    }

    func savePreferences() {
        let ud = UserDefaults.standard
        if let lang = preferredAudioLanguage {
            ud.set(lang, forKey: Self.preferredAudioLanguageKey)
        } else {
            ud.removeObject(forKey: Self.preferredAudioLanguageKey)
        }
        if let lang = preferredSubtitleLanguage {
            ud.set(lang, forKey: Self.preferredSubtitleLanguageKey)
        } else {
            ud.removeObject(forKey: Self.preferredSubtitleLanguageKey)
        }
        ud.set(autoPlayNextEpisode, forKey: Self.autoPlayNextEpisodeKey)
        ud.set(downloadPreferredQuality, forKey: Self.downloadPreferredQualityKey)
        ud.set(allowCellularDownloads, forKey: Self.allowCellularDownloadsKey)
        ud.set(Int(largeDownloadWarningBytes), forKey: Self.largeDownloadWarningBytesKey)
        if let codec = preferredCodec {
            ud.set(codec, forKey: Self.preferredCodecKey)
        } else {
            ud.removeObject(forKey: Self.preferredCodecKey)
        }
        if let source = preferredSource {
            ud.set(source, forKey: Self.preferredSourceKey)
        } else {
            ud.removeObject(forKey: Self.preferredSourceKey)
        }
        ud.set(boostPortugueseAudio, forKey: Self.boostPortugueseAudioKey)
        logger.info("Preferences saved")
    }

    func loadAccount() async {
        guard !realDebridApiKey.isEmpty else {
            accountError = "No Real-Debrid API key configured"
            return
        }
        isLoadingAccount = true
        accountError = nil
        let client = RealDebridClient(apiKey: realDebridApiKey)
        do {
            let user = try await client.validateUser()
            accountUsername = user.username
            accountEmail = user.email
            accountType = user.type
            accountExpiration = user.expiration
            logger.info("Account loaded: \(user.username)")
        } catch {
            accountError = error.localizedDescription
            logger.error("loadAccount failed: \(error)")
        }
        isLoadingAccount = false
    }

    func validateRealDebridKey() async {
        guard !realDebridApiKey.isEmpty else {
            validationResult = .failure("API key is empty")
            return
        }
        isValidating = true
        let client = RealDebridClient(apiKey: realDebridApiKey)
        do {
            let user = try await client.validateUser()
            validationResult = .success("Valid - \(user.username)")
            saveKeys()
        } catch {
            validationResult = .failure("Invalid key: \(error.localizedDescription)")
        }
        isValidating = false
    }

    func calculateCacheSize() {
        let bytes = URLCache.shared.currentDiskUsage
        let mb = Double(bytes) / 1_048_576.0
        cacheSize = String(format: "%.1f MB", mb)
    }

    func clearCache() {
        URLCache.shared.removeAllCachedResponses()
        calculateCacheSize()
        logger.info("Cache cleared")
    }

    func resetAllSettings() {
        let ud = UserDefaults.standard
        let preferenceKeys: [String] = [
            Self.preferredAudioLanguageKey,
            Self.preferredSubtitleLanguageKey,
            Self.autoPlayNextEpisodeKey,
            Self.downloadPreferredQualityKey,
            Self.allowCellularDownloadsKey,
            Self.largeDownloadWarningBytesKey,
            Self.preferredCodecKey,
            Self.preferredSourceKey,
            Self.boostPortugueseAudioKey
        ]
        for key in preferenceKeys {
            ud.removeObject(forKey: key)
        }
        preferredAudioLanguage = nil
        preferredSubtitleLanguage = nil
        autoPlayNextEpisode = true
        downloadPreferredQuality = "1080p"
        allowCellularDownloads = false
        largeDownloadWarningBytes = 5_368_709_120
        preferredCodec = nil
        preferredSource = nil
        boostPortugueseAudio = true
        logger.info("All preference settings reset to defaults")
    }

    func toggleCloudSync() {
        cloudSyncEnabled.toggle()
        UserDefaults.standard.set(cloudSyncEnabled, forKey: Self.cloudSyncEnabledKey)
        logger.info("Cloud sync toggled: \(self.cloudSyncEnabled)")
    }

    // MARK: - Static Accessors

    static var keysAreConfigured: Bool {
        let ud = UserDefaults.standard
        let tmdb = ud.string(forKey: tmdbApiKeyKey) ?? ""
        let rd = ud.string(forKey: realDebridApiKeyKey) ?? ""
        return !tmdb.isEmpty && !rd.isEmpty
    }

    static var largeDownloadThreshold: Int64 {
        let ud = UserDefaults.standard
        guard ud.object(forKey: largeDownloadWarningBytesKey) != nil else {
            return 5_368_709_120
        }
        return Int64(ud.integer(forKey: largeDownloadWarningBytesKey))
    }

    static var preferredDownloadQuality: String? {
        UserDefaults.standard.string(forKey: downloadPreferredQualityKey)
    }

    static var allowCellularDownloads: Bool {
        UserDefaults.standard.bool(forKey: allowCellularDownloadsKey)
    }

    static var boostPortugueseAudio: Bool {
        let ud = UserDefaults.standard
        guard ud.object(forKey: boostPortugueseAudioKey) != nil else { return true }
        return ud.bool(forKey: boostPortugueseAudioKey)
    }

    static var autoPlayNextEpisode: Bool {
        let ud = UserDefaults.standard
        guard ud.object(forKey: autoPlayNextEpisodeKey) != nil else { return true }
        return ud.bool(forKey: autoPlayNextEpisodeKey)
    }
}
