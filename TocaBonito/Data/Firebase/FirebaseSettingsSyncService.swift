// TocaBonito/Data/Firebase/FirebaseSettingsSyncService.swift
@preconcurrency import Foundation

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
        let stream = NotificationCenter.default.notifications(named: UserDefaults.didChangeNotification)
        observeTask = Task { [weak self] in
            for await _ in stream {
                guard let self else { return }
                await self.pushAll()
            }
        }
    }

    func stopObserving() {
        observeTask?.cancel()
        observeTask = nil
    }
}
