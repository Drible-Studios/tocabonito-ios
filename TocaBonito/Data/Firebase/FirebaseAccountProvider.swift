// TocaBonito/Data/Firebase/FirebaseAccountProvider.swift
import Foundation

protocol FirebaseAuthClient: Sendable {
    var currentUserUID: String? { get async }
    func signInAnonymously() async throws -> String
}

final class FirebaseAccountProvider: CloudAccountProvider, @unchecked Sendable {
    private let authClient: any FirebaseAuthClient
    private let keychainStore: KeychainUIDStore

    init(authClient: any FirebaseAuthClient, keychainStore: KeychainUIDStore = KeychainUIDStore()) {
        self.authClient = authClient
        self.keychainStore = keychainStore
    }

    func accountStatus() async throws -> CloudAccountStatus {
        if let _ = await authClient.currentUserUID {
            return .available
        }

        if let _ = keychainStore.load() {
            return .available
        }

        do {
            let uid = try await authClient.signInAnonymously()
            keychainStore.save(uid: uid)
            return .available
        } catch {
            return .couldNotDetermine
        }
    }
}
