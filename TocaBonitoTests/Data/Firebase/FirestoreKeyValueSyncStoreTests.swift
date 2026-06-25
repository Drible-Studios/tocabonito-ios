// TocaBonitoTests/Data/Firebase/FirestoreKeyValueSyncStoreTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("FirestoreKeyValueSyncStore")
struct FirestoreKeyValueSyncStoreTests {

    @Test func setAndRetrieveString() async {
        let store = FirestoreKeyValueSyncStore(documentProvider: MockFirestoreDocumentProvider())
        store.set("en", forKey: "audio_lang")
        #expect(store.string(forKey: "audio_lang") == "en")
    }

    @Test func setAndRetrieveBool() async {
        let store = FirestoreKeyValueSyncStore(documentProvider: MockFirestoreDocumentProvider())
        store.set(true, forKey: "autoplay")
        #expect(store.bool(forKey: "autoplay") == true)
    }

    @Test func setAndRetrieveLongLong() async {
        let store = FirestoreKeyValueSyncStore(documentProvider: MockFirestoreDocumentProvider())
        store.set(Int64(42), forKey: "count")
        #expect(store.longLong(forKey: "count") == 42)
    }

    @Test func removeObject() async {
        let store = FirestoreKeyValueSyncStore(documentProvider: MockFirestoreDocumentProvider())
        store.set("value", forKey: "key")
        store.removeObject(forKey: "key")
        #expect(store.string(forKey: "key") == nil)
    }

    @Test func dictionaryRepresentationReturnsAll() async {
        let store = FirestoreKeyValueSyncStore(documentProvider: MockFirestoreDocumentProvider())
        store.set("pt", forKey: "lang")
        store.set(true, forKey: "boost")
        let dict = store.dictionaryRepresentation
        #expect(dict["lang"] as? String == "pt")
        #expect(dict["boost"] as? Bool == true)
    }

    @Test func synchronizeCallsFlush() async {
        let provider = MockFirestoreDocumentProvider()
        let store = FirestoreKeyValueSyncStore(documentProvider: provider)
        store.set("test", forKey: "k")
        let result = store.synchronize()
        #expect(result == true)
        #expect(provider.flushCallCount == 1)
    }
}
