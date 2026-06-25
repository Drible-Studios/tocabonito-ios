// Debridflix/Domain/Protocols/NotificationObserving.swift
import Foundation

protocol NotificationObserving: Sendable {
    func publisher(for name: Notification.Name) -> AsyncStream<Notification>
    func post(name: Notification.Name, object: Any?, userInfo: [AnyHashable: Any]?)
}

extension NotificationCenter: NotificationObserving {
    func publisher(for name: Notification.Name) -> AsyncStream<Notification> {
        AsyncStream { continuation in
            let observer = addObserver(forName: name, object: nil, queue: nil) { notification in
                continuation.yield(notification)
            }
            continuation.onTermination = { @Sendable _ in
                self.removeObserver(observer)
            }
        }
    }
}
