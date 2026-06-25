// TocaBonito/Domain/Protocols/SettingsSyncService.swift
import Foundation

protocol SettingsSyncService: Sendable {
    func pushAll() async
    func pullAll() async
    func startObserving() async
    func stopObserving() async
}
