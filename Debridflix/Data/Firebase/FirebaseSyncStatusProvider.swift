// Debridflix/Data/Firebase/FirebaseSyncStatusProvider.swift
import Foundation

struct FirebaseSyncState: Sendable {
    let hasPendingWrites: Bool
    let isNetworkAvailable: Bool
    let isAuthenticated: Bool
    let lastSyncDate: Date?
    let error: SyncError?
}

protocol FirebaseSyncStateSource: Sendable {
    func stateStream() -> AsyncStream<FirebaseSyncState>
}

final class FirebaseSyncStatusProvider: SyncStatusProvider, @unchecked Sendable {
    private let stateSource: any FirebaseSyncStateSource
    private let syncEnabled: Bool

    init(stateSource: any FirebaseSyncStateSource, syncEnabled: Bool) {
        self.stateSource = stateSource
        self.syncEnabled = syncEnabled
    }

    func statusStream() -> AsyncStream<SyncStatus> {
        guard syncEnabled else {
            return AsyncStream { continuation in
                continuation.yield(.disabled)
            }
        }

        let source = stateSource
        return AsyncStream { continuation in
            let task = Task {
                for await state in source.stateStream() {
                    let status = Self.mapState(state)
                    continuation.yield(status)
                }
                continuation.finish()
            }
            continuation.onTermination = { @Sendable _ in task.cancel() }
        }
    }

    private static func mapState(_ state: FirebaseSyncState) -> SyncStatus {
        if let error = state.error {
            return .error(error)
        }
        if !state.isAuthenticated {
            return .accountUnavailable
        }
        if !state.isNetworkAvailable {
            return .error(.networkUnavailable)
        }
        if state.hasPendingWrites {
            return .syncing
        }
        return .idle(lastSynced: state.lastSyncDate)
    }
}
