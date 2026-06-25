// Debridflix/Mocks/MockSyncStatusProvider.swift
import Foundation

final class MockSyncStatusProvider: SyncStatusProvider, @unchecked Sendable {
    private var continuation: AsyncStream<SyncStatus>.Continuation?
    var emittedStatuses: [SyncStatus] = []

    func statusStream() -> AsyncStream<SyncStatus> {
        AsyncStream { continuation in
            self.continuation = continuation
            continuation.yield(.disabled)
        }
    }

    func emit(_ status: SyncStatus) {
        emittedStatuses.append(status)
        continuation?.yield(status)
    }
}
