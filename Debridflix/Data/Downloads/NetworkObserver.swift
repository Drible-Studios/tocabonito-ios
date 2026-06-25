// Debridflix/Data/Downloads/NetworkObserver.swift
import Foundation
import Network

enum NetworkType: String, Sendable {
    case wifi
    case cellular
    case none
}

actor NetworkObserver {
    private var monitor: NWPathMonitor?
    private let monitorQueue = DispatchQueue(label: "com.jeffujioka.Debridflix.networkMonitor")
    private(set) var currentType: NetworkType = .none
    private var continuations: [AsyncStream<NetworkType>.Continuation] = []

    func start() {
        guard monitor == nil else { return }
        let monitor = NWPathMonitor()
        self.monitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            let type: NetworkType
            if path.status != .satisfied {
                type = .none
            } else if path.usesInterfaceType(.wifi) {
                type = .wifi
            } else if path.usesInterfaceType(.cellular) {
                type = .cellular
            } else {
                type = .wifi // default to wifi for wired/other
            }
            Task { await self.updateType(type) }
        }
        monitor.start(queue: monitorQueue)
    }

    func stop() {
        monitor?.cancel()
        monitor = nil
        for continuation in continuations {
            continuation.finish()
        }
        continuations.removeAll()
    }

    func changes() -> AsyncStream<NetworkType> {
        AsyncStream { continuation in
            continuation.yield(currentType)
            continuations.append(continuation)
            continuation.onTermination = { _ in
                Task { await self.removeContinuation() }
            }
        }
    }

    private func updateType(_ type: NetworkType) {
        guard type != currentType else { return }
        currentType = type
        for continuation in continuations {
            continuation.yield(type)
        }
    }

    // Best-effort removal: we can't compare continuations by identity in Swift 6,
    // so finished continuations are cleaned up lazily (they will be no-ops on yield).
    private func removeContinuation() {
        // No-op: continuations array is cleared on stop().
        // For long-lived observers, a wrapper with an ID could be used instead.
    }
}

