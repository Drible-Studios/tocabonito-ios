import Foundation

enum DownloadError: LocalizedError, Sendable {
    case invalidTransition(from: DownloadState, to: DownloadState)
    case storageLimitExceeded(needed: Int64, available: Int64)
    case cellularConfirmationRequired(sizeBytes: Int64)
    case integrityCheckFailed(reason: String)
    case resolutionFailed(underlying: String)
    case downloadFailed(underlying: String)
    case fileNotFound(path: String)
    case alreadyDownloaded(existingQuality: String)
    case circuitBreakerOpen(retryAfter: Date)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidTransition(let from, let to):
            return "Invalid state transition: \(from.rawValue) → \(to.rawValue)"
        case .storageLimitExceeded(let needed, let available):
            return "Storage limit exceeded: need \(needed) bytes, have \(available)"
        case .cellularConfirmationRequired(let size):
            return "Cellular confirmation required for \(size) bytes"
        case .integrityCheckFailed(let reason):
            return "Integrity check failed: \(reason)"
        case .resolutionFailed(let underlying):
            return "Stream resolution failed: \(underlying)"
        case .downloadFailed(let underlying):
            return "Download failed: \(underlying)"
        case .fileNotFound(let path):
            return "File not found: \(path)"
        case .alreadyDownloaded(let quality):
            return "Already downloaded in \(quality)"
        case .circuitBreakerOpen(let retryAfter):
            return "Circuit breaker open, retry after \(retryAfter)"
        case .cancelled:
            return "Download cancelled"
        }
    }
}
