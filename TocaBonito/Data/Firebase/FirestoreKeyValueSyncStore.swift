// TocaBonito/Data/Firebase/FirestoreKeyValueSyncStore.swift
import Foundation

protocol FirestoreDocumentProvider: Sendable {
    func setFields(_ fields: [String: Any])
    func getFields() -> [String: Any]
    func flush()
}

final class MockFirestoreDocumentProvider: FirestoreDocumentProvider, @unchecked Sendable {
    private var storage: [String: Any] = [:]
    var flushCallCount = 0

    func setFields(_ fields: [String: Any]) {
        for (key, value) in fields {
            storage[key] = value
        }
    }

    func getFields() -> [String: Any] {
        storage
    }

    func flush() {
        flushCallCount += 1
    }
}

final class FirestoreKeyValueSyncStore: KeyValueSyncStore, @unchecked Sendable {
    private var localCache: [String: Any] = [:]
    private let documentProvider: any FirestoreDocumentProvider

    init(documentProvider: any FirestoreDocumentProvider) {
        self.documentProvider = documentProvider
        self.localCache = documentProvider.getFields()
    }

    func string(forKey key: String) -> String? {
        localCache[key] as? String
    }

    func bool(forKey key: String) -> Bool {
        localCache[key] as? Bool ?? false
    }

    func longLong(forKey key: String) -> Int64 {
        localCache[key] as? Int64 ?? 0
    }

    func set(_ value: Any?, forKey key: String) {
        if let value {
            localCache[key] = value
        } else {
            localCache.removeValue(forKey: key)
        }
    }

    func removeObject(forKey key: String) {
        localCache.removeValue(forKey: key)
    }

    @discardableResult
    func synchronize() -> Bool {
        documentProvider.setFields(localCache)
        documentProvider.flush()
        return true
    }

    var dictionaryRepresentation: [String: Any] {
        localCache
    }

    func applyRemoteFields(_ fields: [String: Any]) {
        localCache = fields
    }
}
