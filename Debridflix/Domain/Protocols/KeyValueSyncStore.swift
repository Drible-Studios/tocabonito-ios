// Debridflix/Domain/Protocols/KeyValueSyncStore.swift
import Foundation

protocol KeyValueSyncStore: Sendable {
    func string(forKey key: String) -> String?
    func bool(forKey key: String) -> Bool
    func longLong(forKey key: String) -> Int64
    func set(_ value: Any?, forKey key: String)
    func removeObject(forKey key: String)
    @discardableResult func synchronize() -> Bool
    var dictionaryRepresentation: [String: Any] { get }
}

extension NSUbiquitousKeyValueStore: KeyValueSyncStore {}
