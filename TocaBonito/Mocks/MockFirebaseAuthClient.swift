// TocaBonito/Mocks/MockFirebaseAuthClient.swift
import Foundation

final class MockFirebaseAuthClient: FirebaseAuthClient, @unchecked Sendable {
    var uid: String?
    var shouldThrow = false

    var currentUserUID: String? {
        get async { uid }
    }

    func signInAnonymously() async throws -> String {
        if shouldThrow { throw NSError(domain: "MockAuth", code: 1, userInfo: [NSLocalizedDescriptionKey: "Auth failed"]) }
        let newUID = uid ?? "mock-anonymous-uid-\(UUID().uuidString.prefix(8))"
        uid = newUID
        return newUID
    }
}
