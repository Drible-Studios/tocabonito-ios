// DebridflixTests/Data/Firebase/FirebaseSettingsSyncServiceTests.swift
import Testing
import Foundation
@testable import Debridflix

@Suite("FirebaseSettingsSyncService")
struct FirebaseSettingsSyncServiceTests {

    private let syncKeys = [
        "debridflix_preferred_audio_language",
        "debridflix_preferred_subtitle_language",
        "debridflix_autoplay_next_episode",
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
        local.set("pt", forKey: "debridflix_preferred_audio_language")
        local.set(true, forKey: "debridflix_autoplay_next_episode")

        await service.pushAll()

        #expect(remote.string(forKey: "debridflix_preferred_audio_language") == "pt")
        #expect(remote.bool(forKey: "debridflix_autoplay_next_episode") == true)
    }

    @Test func pullAllSyncsRemoteToLocal() async {
        let (service, local, remote, _) = makeSUT()
        remote.set("en", forKey: "debridflix_preferred_subtitle_language")

        await service.pullAll()

        #expect(local.string(forKey: "debridflix_preferred_subtitle_language") == "en")
    }

    @Test func pushDoesNotSyncAPIKeys() async {
        let (service, local, remote, _) = makeSUT()
        local.set("secret", forKey: "debridflix_rd_api_key")

        await service.pushAll()

        #expect(remote.string(forKey: "debridflix_rd_api_key") == nil)
    }

    @Test func pullIgnoresKeysNotInSyncList() async {
        let (service, local, remote, _) = makeSUT()
        remote.set("hack", forKey: "debridflix_rd_api_key")

        await service.pullAll()

        #expect(local.string(forKey: "debridflix_rd_api_key") == nil)
    }

    @Test func nilLocalValuesRemoveFromRemote() async {
        let (service, _, remote, _) = makeSUT()
        remote.set("old", forKey: "debridflix_preferred_audio_language")

        await service.pushAll()

        #expect(remote.string(forKey: "debridflix_preferred_audio_language") == nil)
    }
}
