// TocaBonito/App/AppDelegate.swift
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    private var backgroundCompletionHandlers: [String: () -> Void] = [:]

    func application(_ application: UIApplication,
                     handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        backgroundCompletionHandlers[identifier] = completionHandler
    }

    func urlSessionDidFinishEvents(identifier: String) {
        DispatchQueue.main.async {
            self.backgroundCompletionHandlers[identifier]?()
            self.backgroundCompletionHandlers.removeValue(forKey: identifier)
        }
    }
}
