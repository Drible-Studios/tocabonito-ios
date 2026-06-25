// Debridflix/Mocks/MockKeyValueSyncStore.swift
import Foundation

final class MockKeyValueSyncStore: KeyValueSyncStore, @unchecked Sendable {
    var storage: [String: Any] = [:]
    var synchronizeCallCount = 0

    func string(forKey key: String) -> String? { storage[key] as? String }
    func bool(forKey key: String) -> Bool { storage[key] as? Bool ?? false }
    func longLong(forKey key: String) -> Int64 { storage[key] as? Int64 ?? 0 }
    func set(_ value: Any?, forKey key: String) { storage[key] = value }
    func removeObject(forKey key: String) { storage.removeValue(forKey: key) }
    @discardableResult func synchronize() -> Bool { synchronizeCallCount += 1; return true }
    var dictionaryRepresentation: [String: Any] { storage }
}
