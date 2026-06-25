// Debridflix/Data/Firebase/FirebaseSettingsSyncService.swift
import Foundation

actor FirebaseSettingsSyncService: SettingsSyncService {
    private let localStore: any KeyValueStore
    private let remoteStore: FirestoreKeyValueSyncStore
    private let syncKeys: [String]
    private var observeTask: Task<Void, Never>?

    init(
        localStore: any KeyValueStore,
        remoteStore: FirestoreKeyValueSyncStore,
        syncKeys: [String]
    ) {
        self.localStore = localStore
        self.remoteStore = remoteStore
        self.syncKeys = syncKeys
    }

    func pushAll() {
        for key in syncKeys {
            if let value = localStore.object(forKey: key) {
                remoteStore.set(value, forKey: key)
            } else {
                remoteStore.removeObject(forKey: key)
            }
        }
        remoteStore.synchronize()
    }

    func pullAll() {
        let remote = remoteStore.dictionaryRepresentation
        for key in syncKeys {
            if let value = remote[key] {
                localStore.set(value, forKey: key)
            }
        }
    }

    func startObserving() {
        guard observeTask == nil else { return }
        observeTask = Task { [weak self] in
            guard let self else { return }
            // Observation is handled by LiveFirestoreDocumentProvider.startListening()
            // which calls applyRemoteFields on the store. We just need to
            // periodically check for remote changes and apply to local.
            _ = self
        }
    }

    func stopObserving() {
        observeTask?.cancel()
        observeTask = nil
    }
}
