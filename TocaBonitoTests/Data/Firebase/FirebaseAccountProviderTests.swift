// TocaBonitoTests/Data/Firebase/FirebaseAccountProviderTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("FirebaseAccountProvider")
struct FirebaseAccountProviderTests {

    @Test func accountAvailableWhenUserExists() async throws {
        let authClient = MockFirebaseAuthClient()
        authClient.uid = "existing-uid"
        let provider = FirebaseAccountProvider(
            authClient: authClient,
            keychainStore: KeychainUIDStore(service: "test.provider.1")
        )

        let status = try await provider.accountStatus()
        #expect(status == .available)
    }

    @Test func signsInAnonymouslyWhenNoUser() async throws {
        let authClient = MockFirebaseAuthClient()
        authClient.uid = nil
        let keychain = KeychainUIDStore(service: "test.provider.2")
        keychain.delete()
        let provider = FirebaseAccountProvider(authClient: authClient, keychainStore: keychain)

        let status = try await provider.accountStatus()
        #expect(status == .available)
        #expect(keychain.load() != nil)
    }

    @Test func returnsCouldNotDetermineOnAuthFailure() async throws {
        let authClient = MockFirebaseAuthClient()
        authClient.uid = nil
        authClient.shouldThrow = true
        let keychain = KeychainUIDStore(service: "test.provider.3")
        keychain.delete()
        let provider = FirebaseAccountProvider(authClient: authClient, keychainStore: keychain)

        let status = try await provider.accountStatus()
        #expect(status == .couldNotDetermine)
    }

    @Test func usesKeychainUIDWhenAuthHasNoUser() async throws {
        let authClient = MockFirebaseAuthClient()
        authClient.uid = nil
        let keychain = KeychainUIDStore(service: "test.provider.4")
        keychain.save(uid: "keychain-saved-uid")
        let provider = FirebaseAccountProvider(authClient: authClient, keychainStore: keychain)

        let status = try await provider.accountStatus()
        #expect(status == .available)
    }
}
