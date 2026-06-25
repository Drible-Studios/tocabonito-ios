// TocaBonito/Mocks/MockCloudAccountProvider.swift
import Foundation

final class MockCloudAccountProvider: CloudAccountProvider, @unchecked Sendable {
    var status: CloudAccountStatus = .available
    var shouldThrow = false

    func accountStatus() async throws -> CloudAccountStatus {
        if shouldThrow { throw NSError(domain: "MockCloud", code: 1) }
        return status
    }
}
