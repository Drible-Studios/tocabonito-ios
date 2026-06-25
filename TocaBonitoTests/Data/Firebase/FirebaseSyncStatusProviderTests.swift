// TocaBonitoTests/Data/Firebase/FirebaseSyncStatusProviderTests.swift
import Testing
import Foundation
@testable import TocaBonito

// Actor-isolated collector to safely capture async stream values under Swift 6 strict concurrency
private actor StatusCollector {
    private(set) var statuses: [SyncStatus] = []

    func append(_ status: SyncStatus) {
        statuses.append(status)
    }

    func contains(_ status: SyncStatus) -> Bool {
        statuses.contains(status)
    }

    func first() -> SyncStatus? {
        statuses.first
    }

    func count() -> Int {
        statuses.count
    }
}

@Suite("FirebaseSyncStatusProvider", .serialized)
struct FirebaseSyncStatusProviderTests {

    @Test func emitsSyncingWhenPendingWrites() async {
        let source = MockFirebaseSyncStateSource()
        let provider = FirebaseSyncStatusProvider(stateSource: source, syncEnabled: true)
        let stream = provider.statusStream()
        let collector = StatusCollector()

        let task = Task {
            for await status in stream {
                await collector.append(status)
                if await collector.count() >= 1 { break }
            }
        }

        // Allow nested tasks (outer consumer + inner source loop) to start iterating
        try? await Task.sleep(for: .milliseconds(10))

        source.emit(FirebaseSyncState(
            hasPendingWrites: true,
            isNetworkAvailable: true,
            isAuthenticated: true,
            lastSyncDate: nil,
            error: nil
        ))

        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        #expect(await collector.contains(.syncing))
    }

    @Test func emitsIdleWhenNoPendingWrites() async {
        let source = MockFirebaseSyncStateSource()
        let provider = FirebaseSyncStatusProvider(stateSource: source, syncEnabled: true)
        let stream = provider.statusStream()
        let collector = StatusCollector()

        let task = Task {
            for await status in stream {
                await collector.append(status)
                if await collector.count() >= 1 { break }
            }
        }

        try? await Task.sleep(for: .milliseconds(10))

        let now = Date()
        source.emit(FirebaseSyncState(
            hasPendingWrites: false,
            isNetworkAvailable: true,
            isAuthenticated: true,
            lastSyncDate: now,
            error: nil
        ))

        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        #expect(await collector.contains(.idle(lastSynced: now)))
    }

    @Test func emitsNetworkErrorWhenOffline() async {
        let source = MockFirebaseSyncStateSource()
        let provider = FirebaseSyncStatusProvider(stateSource: source, syncEnabled: true)
        let stream = provider.statusStream()
        let collector = StatusCollector()

        let task = Task {
            for await status in stream {
                await collector.append(status)
                if await collector.count() >= 1 { break }
            }
        }

        try? await Task.sleep(for: .milliseconds(10))

        source.emit(FirebaseSyncState(
            hasPendingWrites: false,
            isNetworkAvailable: false,
            isAuthenticated: true,
            lastSyncDate: nil,
            error: nil
        ))

        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        #expect(await collector.contains(.error(.networkUnavailable)))
    }

    @Test func emitsAccountUnavailableWhenNotAuthenticated() async {
        let source = MockFirebaseSyncStateSource()
        let provider = FirebaseSyncStatusProvider(stateSource: source, syncEnabled: true)
        let stream = provider.statusStream()
        let collector = StatusCollector()

        let task = Task {
            for await status in stream {
                await collector.append(status)
                if await collector.count() >= 1 { break }
            }
        }

        try? await Task.sleep(for: .milliseconds(10))

        source.emit(FirebaseSyncState(
            hasPendingWrites: false,
            isNetworkAvailable: true,
            isAuthenticated: false,
            lastSyncDate: nil,
            error: nil
        ))

        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        #expect(await collector.contains(.accountUnavailable))
    }

    @Test func emitsDisabledWhenSyncOff() async {
        let source = MockFirebaseSyncStateSource()
        let provider = FirebaseSyncStatusProvider(stateSource: source, syncEnabled: false)
        let stream = provider.statusStream()
        let collector = StatusCollector()

        let task = Task {
            for await status in stream {
                await collector.append(status)
                if await collector.count() >= 1 { break }
            }
        }

        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        #expect(await collector.first() == .disabled)
    }

    @Test func emitsQuotaExceededError() async {
        let source = MockFirebaseSyncStateSource()
        let provider = FirebaseSyncStatusProvider(stateSource: source, syncEnabled: true)
        let stream = provider.statusStream()
        let collector = StatusCollector()

        let task = Task {
            for await status in stream {
                await collector.append(status)
                if await collector.count() >= 1 { break }
            }
        }

        try? await Task.sleep(for: .milliseconds(10))

        source.emit(FirebaseSyncState(
            hasPendingWrites: false,
            isNetworkAvailable: true,
            isAuthenticated: true,
            lastSyncDate: nil,
            error: .quotaExceeded
        ))

        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        #expect(await collector.contains(.error(.quotaExceeded)))
    }
}
