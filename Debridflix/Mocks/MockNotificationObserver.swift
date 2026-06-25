@preconcurrency import Foundation

final class MockNotificationObserver: NotificationObserving, @unchecked Sendable {
    private var continuations: [Notification.Name: AsyncStream<Notification>.Continuation] = [:]
    var postedNotifications: [(name: Notification.Name, userInfo: [AnyHashable: Any]?)] = []

    func publisher(for name: Notification.Name) -> AsyncStream<Notification> {
        AsyncStream { continuation in
            self.continuations[name] = continuation
        }
    }

    func post(name: Notification.Name, object: Any?, userInfo: [AnyHashable: Any]?) {
        postedNotifications.append((name: name, userInfo: userInfo))
        let notification = Notification(name: name, object: object, userInfo: userInfo)
        continuations[name]?.yield(notification)
    }

    func simulateExternalChange(keys: [String]) {
        let userInfo: [AnyHashable: Any] = [NSUbiquitousKeyValueStoreChangedKeysKey: keys]
        post(name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, userInfo: userInfo)
    }
}
