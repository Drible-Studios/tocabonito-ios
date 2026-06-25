// Debridflix/Domain/Protocols/CloudAccountProvider.swift
import Foundation

enum CloudAccountStatus: String, Sendable {
    case available
    case noAccount
    case restricted
    case couldNotDetermine
    case temporarilyUnavailable
}

protocol CloudAccountProvider: Sendable {
    func accountStatus() async throws -> CloudAccountStatus
}
