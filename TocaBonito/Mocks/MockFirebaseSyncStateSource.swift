// TocaBonito/Mocks/MockFirebaseSyncStateSource.swift
import Foundation

final class MockFirebaseSyncStateSource: FirebaseSyncStateSource, @unchecked Sendable {
    private var continuation: AsyncStream<FirebaseSyncState>.Continuation?

    func stateStream() -> AsyncStream<FirebaseSyncState> {
        AsyncStream { continuation in
            self.continuation = continuation
        }
    }

    func emit(_ state: FirebaseSyncState) {
        continuation?.yield(state)
    }
}
