// Debridflix/Data/Firebase/LiveFirebaseSyncStateSource.swift
import FirebaseAuth
@preconcurrency import FirebaseFirestore
import Foundation
import Network

final class LiveFirebaseSyncStateSource: FirebaseSyncStateSource, @unchecked Sendable {
    private let db = Firestore.firestore()
    private let monitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.jeffujioka.Debridflix.syncStatusMonitor")

    func stateStream() -> AsyncStream<FirebaseSyncState> {
        AsyncStream { [weak self] continuation in
            guard let self else {
                continuation.finish()
                return
            }

            // Use a lock-protected state container to satisfy Swift 6 concurrency rules
            let state = SyncStateBox()

            self.monitor.pathUpdateHandler = { path in
                state.isNetworkAvailable = path.status == .satisfied
                continuation.yield(state.makeFirebaseSyncState())
            }
            self.monitor.start(queue: self.monitorQueue)

            guard let uid = Auth.auth().currentUser?.uid else {
                continuation.yield(FirebaseSyncState(
                    hasPendingWrites: false,
                    isNetworkAvailable: true,
                    isAuthenticated: false,
                    lastSyncDate: nil,
                    error: nil
                ))
                return
            }

            let settingsRef = self.db.collection("users").document(uid)
            let listenerHandle = ListenerHandle()
            let listener = settingsRef.addSnapshotListener { snapshot, error in
                if let error = error as NSError? {
                    if error.domain == FirestoreErrorDomain && error.code == FirestoreErrorCode.resourceExhausted.rawValue {
                        continuation.yield(FirebaseSyncState(
                            hasPendingWrites: false,
                            isNetworkAvailable: state.isNetworkAvailable,
                            isAuthenticated: true,
                            lastSyncDate: state.lastSyncDate,
                            error: .quotaExceeded
                        ))
                        return
                    }
                }

                state.hasPendingWrites = snapshot?.metadata.hasPendingWrites ?? false
                if !state.hasPendingWrites && snapshot != nil {
                    state.lastSyncDate = Date()
                }

                continuation.yield(state.makeFirebaseSyncState())
            }
            listenerHandle.registration = listener

            continuation.onTermination = { @Sendable [weak self] _ in
                listenerHandle.registration?.remove()
                self?.monitor.cancel()
            }
        }
    }
}

// MARK: - Helpers

/// Thread-safe mutable state container
private final class SyncStateBox: @unchecked Sendable {
    private let lock = NSLock()

    private var _hasPendingWrites = false
    private var _isNetworkAvailable = true
    private var _lastSyncDate: Date?

    var hasPendingWrites: Bool {
        get { lock.withLock { _hasPendingWrites } }
        set { lock.withLock { _hasPendingWrites = newValue } }
    }

    var isNetworkAvailable: Bool {
        get { lock.withLock { _isNetworkAvailable } }
        set { lock.withLock { _isNetworkAvailable = newValue } }
    }

    var lastSyncDate: Date? {
        get { lock.withLock { _lastSyncDate } }
        set { lock.withLock { _lastSyncDate = newValue } }
    }

    func makeFirebaseSyncState() -> FirebaseSyncState {
        lock.withLock {
            FirebaseSyncState(
                hasPendingWrites: _hasPendingWrites,
                isNetworkAvailable: _isNetworkAvailable,
                isAuthenticated: Auth.auth().currentUser != nil,
                lastSyncDate: _lastSyncDate,
                error: nil
            )
        }
    }
}

/// Wrapper to allow passing ListenerRegistration across concurrency boundaries
private final class ListenerHandle: @unchecked Sendable {
    var registration: (any ListenerRegistration)?
}
