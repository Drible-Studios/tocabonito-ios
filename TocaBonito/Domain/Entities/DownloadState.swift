import Foundation

enum DownloadState: String, Codable, Sendable, CaseIterable {
    case queued
    case resolving
    case downloading
    case paused
    case verifying
    case completed
    case failed
    case cancelled
}

enum PauseReason: String, Codable, Sendable {
    case userRequested
    case networkLost
    case cellularNotAllowed
    case storageFull
}

enum DownloadPriority: Int, Codable, Sendable, Comparable {
    case autoNextEpisode = 50
    case userInitiated = 100

    static func < (lhs: DownloadPriority, rhs: DownloadPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

struct DownloadStateMachine: Sendable {
    static func canTransition(from: DownloadState, to: DownloadState) -> Bool {
        switch (from, to) {
        case (.queued, .resolving),
             (.queued, .cancelled),
             (.resolving, .downloading),
             (.resolving, .failed),
             (.downloading, .paused),
             (.downloading, .verifying),
             (.downloading, .failed),
             (.downloading, .cancelled),
             (.paused, .queued),
             (.paused, .resolving),
             (.paused, .cancelled),
             (.verifying, .completed),
             (.verifying, .failed),
             (.failed, .queued),
             (.failed, .cancelled):
            return true
        default:
            return false
        }
    }

    @discardableResult
    static func transition(from: DownloadState, to: DownloadState) throws -> DownloadState {
        guard canTransition(from: from, to: to) else {
            throw DownloadError.invalidTransition(from: from, to: to)
        }
        return to
    }
}
