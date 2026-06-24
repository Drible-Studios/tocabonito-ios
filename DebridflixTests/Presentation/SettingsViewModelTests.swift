import Testing
import Foundation
@testable import Debridflix

@Suite("SettingsViewModel", .serialized)
@MainActor
struct SettingsViewModelTests {

    // Keys used in tests — mirrors the static keys in SettingsViewModel
    private let tmdbKey = SettingsViewModel.tmdbApiKeyKey
    private let rdKey = SettingsViewModel.realDebridApiKeyKey
    private let audioLangKey = SettingsViewModel.preferredAudioLanguageKey
    private let subtitleLangKey = SettingsViewModel.preferredSubtitleLanguageKey
    private let autoPlayKey = SettingsViewModel.autoPlayNextEpisodeKey
    private let qualityKey = SettingsViewModel.downloadPreferredQualityKey
    private let cellularKey = SettingsViewModel.allowCellularDownloadsKey
    private let sizeWarningKey = SettingsViewModel.largeDownloadWarningBytesKey
    private let boostPTKey = SettingsViewModel.boostPortugueseAudioKey

    private func clearAll() {
        let ud = UserDefaults.standard
        // Set API key strings to empty so keysAreConfigured returns false
        ud.set("", forKey: SettingsViewModel.tmdbApiKeyKey)
        ud.set("", forKey: SettingsViewModel.realDebridApiKeyKey)
        // Remove all other preference keys
        for key in [
            SettingsViewModel.openSubtitlesApiKeyKey,
            SettingsViewModel.openSubtitlesUsernameKey,
            SettingsViewModel.openSubtitlesPasswordKey,
            SettingsViewModel.preferredAudioLanguageKey,
            SettingsViewModel.preferredSubtitleLanguageKey,
            SettingsViewModel.autoPlayNextEpisodeKey,
            SettingsViewModel.downloadPreferredQualityKey,
            SettingsViewModel.allowCellularDownloadsKey,
            SettingsViewModel.largeDownloadWarningBytesKey,
            SettingsViewModel.preferredCodecKey,
            SettingsViewModel.preferredSourceKey,
            SettingsViewModel.boostPortugueseAudioKey
        ] {
            ud.removeObject(forKey: key)
        }
    }

    @Test func keysAreConfiguredReturnsFalseWhenEmpty() {
        clearAll()
        #expect(SettingsViewModel.keysAreConfigured == false)
    }

    @Test func keysAreConfiguredReturnsTrueWhenSet() {
        clearAll()
        UserDefaults.standard.set("tmdb_abc", forKey: tmdbKey)
        UserDefaults.standard.set("rd_xyz", forKey: rdKey)
        #expect(SettingsViewModel.keysAreConfigured == true)
        clearAll()
    }

    @Test func saveKeysPersistsToUserDefaults() {
        clearAll()
        let vm = SettingsViewModel()
        vm.tmdbApiKey = "tmdb_test_key"
        vm.realDebridApiKey = "rd_test_key"
        vm.openSubtitlesApiKey = "os_key"
        vm.openSubtitlesUsername = "os_user"
        vm.openSubtitlesPassword = "os_pass"
        vm.saveKeys()

        let ud = UserDefaults.standard
        #expect(ud.string(forKey: tmdbKey) == "tmdb_test_key")
        #expect(ud.string(forKey: rdKey) == "rd_test_key")
        #expect(ud.string(forKey: SettingsViewModel.openSubtitlesApiKeyKey) == "os_key")
        #expect(ud.string(forKey: SettingsViewModel.openSubtitlesUsernameKey) == "os_user")
        #expect(ud.string(forKey: SettingsViewModel.openSubtitlesPasswordKey) == "os_pass")
        clearAll()
    }

    @Test func savePreferencesPersistsPlaybackSettings() {
        clearAll()
        let vm = SettingsViewModel()
        vm.preferredAudioLanguage = "pt"
        vm.preferredSubtitleLanguage = "en"
        vm.autoPlayNextEpisode = false
        vm.savePreferences()

        let ud = UserDefaults.standard
        #expect(ud.string(forKey: audioLangKey) == "pt")
        #expect(ud.string(forKey: subtitleLangKey) == "en")
        #expect(ud.bool(forKey: autoPlayKey) == false)
        clearAll()
    }

    @Test func savePreferencesPersistsDownloadSettings() {
        clearAll()
        let vm = SettingsViewModel()
        vm.downloadPreferredQuality = "4K"
        vm.allowCellularDownloads = true
        vm.largeDownloadWarningBytes = 10_737_418_240
        vm.savePreferences()

        let ud = UserDefaults.standard
        #expect(ud.string(forKey: qualityKey) == "4K")
        #expect(ud.bool(forKey: cellularKey) == true)
        #expect(Int64(ud.integer(forKey: sizeWarningKey)) == 10_737_418_240)
        clearAll()
    }

    @Test func largeDownloadThresholdDefaultsTo5GB() {
        clearAll()
        #expect(SettingsViewModel.largeDownloadThreshold == 5_368_709_120)
    }

    @Test func largeDownloadThresholdReadsFromDefaults() {
        clearAll()
        UserDefaults.standard.set(10_737_418_240, forKey: sizeWarningKey)
        #expect(SettingsViewModel.largeDownloadThreshold == 10_737_418_240)
        clearAll()
    }

    @Test func boostPortugueseAudioDefaultsToTrue() {
        clearAll()
        #expect(SettingsViewModel.boostPortugueseAudio == true)
    }

    @Test func clearCacheResetsURLCache() {
        let vm = SettingsViewModel()
        // Verify calculateCacheSize sets a valid MB string before clear
        vm.calculateCacheSize()
        #expect(vm.cacheSize.hasSuffix(" MB"))
        // clearCache should call removeAllCachedResponses and recalculate cacheSize
        // Memory cache is cleared synchronously; disk may lag, so verify format only
        vm.clearCache()
        #expect(vm.cacheSize.hasSuffix(" MB"))
        // Memory usage should be 0 immediately after removeAllCachedResponses
        #expect(URLCache.shared.currentMemoryUsage == 0)
    }
}
