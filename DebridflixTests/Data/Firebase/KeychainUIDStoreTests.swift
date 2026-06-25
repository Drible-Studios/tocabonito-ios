// DebridflixTests/Data/Firebase/KeychainUIDStoreTests.swift
import Testing
import Foundation
@testable import Debridflix

@Suite("KeychainUIDStore")
struct KeychainUIDStoreTests {

    private let store = KeychainUIDStore(service: "com.jeffujioka.Debridflix.test.uid")

    init() {
        store.delete()
    }

    @Test func saveAndLoadUID() {
        store.save(uid: "test-uid-123")
        #expect(store.load() == "test-uid-123")
    }

    @Test func loadReturnsNilWhenEmpty() {
        #expect(store.load() == nil)
    }

    @Test func deleteRemovesUID() {
        store.save(uid: "uid-to-delete")
        store.delete()
        #expect(store.load() == nil)
    }

    @Test func saveOverwritesExisting() {
        store.save(uid: "first")
        store.save(uid: "second")
        #expect(store.load() == "second")
    }
}
