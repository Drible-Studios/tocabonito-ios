// Debridflix/Mocks/MockSettingsSyncService.swift
import Foundation

actor MockSettingsSyncService: SettingsSyncService {
    var pushCallCount = 0
    var pullCallCount = 0
    var isObserving = false

    func pushAll() { pushCallCount += 1 }
    func pullAll() { pullCallCount += 1 }
    func startObserving() { isObserving = true }
    func stopObserving() { isObserving = false }
}
