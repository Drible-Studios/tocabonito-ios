// TocaBonitoTests/Data/Sync/SettingsSyncServiceTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("iCloudSettingsSyncService")
struct SettingsSyncServiceTests {

    private let syncKeys = [
        "tocabonito_preferred_audio_language",
        "tocabonito_preferred_subtitle_language",
        "tocabonito_autoplay_next_episode",
        "tocabonito_download_preferred_quality",
        "tocabonito_download_cellular",
        "tocabonito_preferred_codec",
        "tocabonito_preferred_source",
        "tocabonito_boost_pt_audio",
    ]

    private func makeSUT() -> (iCloudSettingsSyncService, InMemoryKeyValueStore, MockKeyValueSyncStore, MockNotificationObserver) {
        let local = InMemoryKeyValueStore()
        let remote = MockKeyValueSyncStore()
        let notifications = MockNotificationObserver()
        let service = iCloudSettingsSyncService(
            localStore: local,
            remoteStore: remote,
            notifications: notifications,
            syncKeys: syncKeys
        )
        return (service, local, remote, notifications)
    }

    @Test func pushLocalChangesToRemote() async {
        let (service, local, remote, _) = makeSUT()
        local.set("pt", forKey: "tocabonito_preferred_audio_language")
        local.set(true, forKey: "tocabonito_boost_pt_audio")

        await service.pushAll()

        #expect(remote.storage["tocabonito_preferred_audio_language"] as? String == "pt")
        #expect(remote.storage["tocabonito_boost_pt_audio"] as? Bool == true)
        #expect(remote.synchronizeCallCount == 1)
    }

    @Test func pullRemoteChangesToLocal() async {
        let (service, local, remote, _) = makeSUT()
        remote.storage["tocabonito_preferred_codec"] = "H265"
        remote.storage["tocabonito_download_preferred_quality"] = "4K"

        await service.pullAll()

        #expect(local.string(forKey: "tocabonito_preferred_codec") == "H265")
        #expect(local.string(forKey: "tocabonito_download_preferred_quality") == "4K")
    }

    @Test func pullIgnoresKeysNotInSyncList() async {
        let (service, local, remote, _) = makeSUT()
        remote.storage["tocabonito_realdebrid_api_key"] = "secret"

        await service.pullAll()

        #expect(local.string(forKey: "tocabonito_realdebrid_api_key") == nil)
    }

    @Test func pushIgnoresKeysNotInSyncList() async {
        let (service, local, remote, _) = makeSUT()
        local.set("secret", forKey: "tocabonito_realdebrid_api_key")

        await service.pushAll()

        #expect(remote.storage["tocabonito_realdebrid_api_key"] == nil)
    }

    @Test func handleRemoteChangeNotification() async {
        let (service, local, remote, notifications) = makeSUT()
        remote.storage["tocabonito_preferred_audio_language"] = "en"

        await service.startObserving()
        notifications.simulateExternalChange(keys: ["tocabonito_preferred_audio_language"])

        try? await Task.sleep(for: .milliseconds(50))
        #expect(local.string(forKey: "tocabonito_preferred_audio_language") == "en")
    }

    @Test func nilValuesAreRemovedFromRemote() async {
        let (service, _, remote, _) = makeSUT()
        remote.storage["tocabonito_preferred_codec"] = "H264"

        await service.pushAll()

        #expect(remote.storage["tocabonito_preferred_codec"] == nil)
    }
}
