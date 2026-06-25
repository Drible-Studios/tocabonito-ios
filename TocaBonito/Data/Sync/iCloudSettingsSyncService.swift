// TocaBonito/Data/Sync/iCloudSettingsSyncService.swift
@preconcurrency import Foundation

actor iCloudSettingsSyncService: SettingsSyncService {
    private let localStore: any KeyValueStore
    private let remoteStore: any KeyValueSyncStore
    private let notifications: any NotificationObserving
    private let syncKeys: [String]
    private var observeTask: Task<Void, Never>?

    init(
        localStore: any KeyValueStore,
        remoteStore: any KeyValueSyncStore,
        notifications: any NotificationObserving,
        syncKeys: [String]
    ) {
        self.localStore = localStore
        self.remoteStore = remoteStore
        self.notifications = notifications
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
        let stream = notifications.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
        observeTask = Task { [weak self] in
            for await notification in stream {
                guard let self else { return }
                let changedKeys = notification.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String] ?? []
                await self.handleRemoteChange(keys: changedKeys)
            }
        }
    }

    func stopObserving() {
        observeTask?.cancel()
        observeTask = nil
    }

    private func handleRemoteChange(keys: [String]) {
        let remote = remoteStore.dictionaryRepresentation
        let relevantKeys = keys.filter { syncKeys.contains($0) }
        for key in relevantKeys {
            if let value = remote[key] {
                localStore.set(value, forKey: key)
            }
        }
    }
}
