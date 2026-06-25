// TocaBonitoTests/Data/Sync/KeyValueStoreTests.swift
import Testing
@testable import TocaBonito

@Suite("InMemoryKeyValueStore")
struct KeyValueStoreTests {

    @Test func setAndGetString() {
        let store = InMemoryKeyValueStore()
        store.set("hello", forKey: "key1")
        #expect(store.string(forKey: "key1") == "hello")
    }

    @Test func setAndGetBool() {
        let store = InMemoryKeyValueStore()
        store.set(true, forKey: "flag")
        #expect(store.bool(forKey: "flag") == true)
    }

    @Test func removeObject() {
        let store = InMemoryKeyValueStore()
        store.set("value", forKey: "key")
        store.removeObject(forKey: "key")
        #expect(store.string(forKey: "key") == nil)
    }

    @Test func defaultsToNilOrZero() {
        let store = InMemoryKeyValueStore()
        #expect(store.string(forKey: "missing") == nil)
        #expect(store.bool(forKey: "missing") == false)
        #expect(store.integer(forKey: "missing") == 0)
    }

    @Test func isolatedBetweenInstances() {
        let store1 = InMemoryKeyValueStore()
        let store2 = InMemoryKeyValueStore()
        store1.set("a", forKey: "key")
        #expect(store2.string(forKey: "key") == nil)
    }
}
