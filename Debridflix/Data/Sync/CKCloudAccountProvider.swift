// Debridflix/Data/Sync/CKCloudAccountProvider.swift
import Foundation
import CloudKit

struct CKCloudAccountProvider: CloudAccountProvider {
    func accountStatus() async throws -> CloudAccountStatus {
        let status = try await CKContainer.default().accountStatus()
        switch status {
        case .available: return .available
        case .noAccount: return .noAccount
        case .restricted: return .restricted
        case .couldNotDetermine: return .couldNotDetermine
        case .temporarilyUnavailable: return .temporarilyUnavailable
        @unknown default: return .couldNotDetermine
        }
    }
}
