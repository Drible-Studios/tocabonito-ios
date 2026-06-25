// TocaBonitoTests/Data/Firebase/FirebaseSettingsSyncServiceTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("FirebaseSettingsSyncService")
struct FirebaseSettingsSyncServiceTests {

    private let syncKeys = [
        "tocabonito_preferred_audio_language",
        "tocabonito_preferred_subtitle_language",
        "tocabonito_autoplay_next_episode",
    ]

    private func makeSUT() -> (FirebaseSettingsSyncService, InMemoryKeyValueStore, FirestoreKeyValueSyncStore, MockFirestoreDocumentProvider) {
        let local = InMemoryKeyValueStore()
        let docProvider = MockFirestoreDocumentProvider()
        let remote = FirestoreKeyValueSyncStore(documentProvider: docProvider)
        let service = FirebaseSettingsSyncService(
            localStore: local,
            remoteStore: remote,
            syncKeys: syncKeys
        )
        return (service, local, remote, docProvider)
    }

    @Test func pushAllSyncsLocalToRemote() async {
        let (service, local, remote, _) = makeSUT()
        local.set("pt", forKey: "tocabonito_preferred_audio_language")
        local.set(true, forKey: "tocabonito_autoplay_next_episode")

        await service.pushAll()

        #expect(remote.string(forKey: "tocabonito_preferred_audio_language") == "pt")
        #expect(remote.bool(forKey: "tocabonito_autoplay_next_episode") == true)
    }

    @Test func pullAllSyncsRemoteToLocal() async {
        let (service, local, remote, _) = makeSUT()
        remote.set("en", forKey: "tocabonito_preferred_subtitle_language")

        await service.pullAll()

        #expect(local.string(forKey: "tocabonito_preferred_subtitle_language") == "en")
    }

    @Test func pushDoesNotSyncAPIKeys() async {
        let (service, local, remote, _) = makeSUT()
        local.set("secret", forKey: "tocabonito_rd_api_key")

        await service.pushAll()

        #expect(remote.string(forKey: "tocabonito_rd_api_key") == nil)
    }

    @Test func pullIgnoresKeysNotInSyncList() async {
        let (service, local, remote, _) = makeSUT()
        remote.set("hack", forKey: "tocabonito_rd_api_key")

        await service.pullAll()

        #expect(local.string(forKey: "tocabonito_rd_api_key") == nil)
    }

    @Test func nilLocalValuesRemoveFromRemote() async {
        let (service, _, remote, _) = makeSUT()
        remote.set("old", forKey: "tocabonito_preferred_audio_language")

        await service.pushAll()

        #expect(remote.string(forKey: "tocabonito_preferred_audio_language") == nil)
    }
}
