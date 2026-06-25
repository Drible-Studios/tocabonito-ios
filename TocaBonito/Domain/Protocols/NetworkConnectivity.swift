// TocaBonito/Domain/Protocols/NetworkConnectivity.swift
import Foundation

protocol NetworkConnectivity: Sendable {
    func currentNetworkType() async -> NetworkType
    func changes() -> AsyncStream<NetworkType>
}
