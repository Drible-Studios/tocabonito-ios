// Debridflix/Domain/Protocols/SyncStatusProvider.swift
import Foundation

enum SyncStatus: Sendable, Equatable {
    case disabled
    case idle(lastSynced: Date?)
    case syncing
    case error(SyncError)
    case accountUnavailable
}

enum SyncError: String, Sendable, Equatable {
    case quotaExceeded
    case networkUnavailable
    case accountChanged
    case unknown
}

protocol SyncStatusProvider: Sendable {
    func statusStream() -> AsyncStream<SyncStatus>
}
