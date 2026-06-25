// TocaBonito/Mocks/MockNetworkConnectivity.swift
import Foundation

final class MockNetworkConnectivity: NetworkConnectivity, @unchecked Sendable {
    private var _currentType: NetworkType = .wifi
    private var continuation: AsyncStream<NetworkType>.Continuation?

    func currentNetworkType() async -> NetworkType {
        _currentType
    }

    func changes() -> AsyncStream<NetworkType> {
        AsyncStream { continuation in
            self.continuation = continuation
            continuation.yield(self._currentType)
        }
    }

    func simulateChange(to type: NetworkType) {
        _currentType = type
        continuation?.yield(type)
    }
}
