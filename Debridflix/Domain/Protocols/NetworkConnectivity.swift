// Debridflix/Domain/Protocols/NetworkConnectivity.swift
import Foundation

protocol NetworkConnectivity: Sendable {
    var currentType: NetworkType { get async }
    func changes() -> AsyncStream<NetworkType>
}
