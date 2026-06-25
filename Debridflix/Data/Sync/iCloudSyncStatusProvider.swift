// Debridflix/Data/Sync/iCloudSyncStatusProvider.swift
import Foundation

final class iCloudSyncStatusProvider: SyncStatusProvider, @unchecked Sendable {
    private let accountProvider: any CloudAccountProvider
    private var continuation: AsyncStream<SyncStatus>.Continuation?

    init(accountProvider: any CloudAccountProvider) {
        self.accountProvider = accountProvider
    }

    func statusStream() -> AsyncStream<SyncStatus> {
        AsyncStream { continuation in
            self.continuation = continuation
            Task {
                do {
                    let status = try await self.accountProvider.accountStatus()
                    switch status {
                    case .available:
                        continuation.yield(.idle(lastSynced: nil))
                    case .noAccount, .restricted:
                        continuation.yield(.accountUnavailable)
                    case .couldNotDetermine, .temporarilyUnavailable:
                        continuation.yield(.error(.unknown))
                    }
                } catch {
                    continuation.yield(.error(.unknown))
                }
            }
        }
    }
}
