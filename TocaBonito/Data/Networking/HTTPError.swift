import Foundation

enum HTTPError: LocalizedError, Sendable {
    case invalidURL
    case unauthorized
    case notFound
    case unavailable
    case serverError(statusCode: Int)
    case decodingFailed(any Error & Sendable)
    case networkError(any Error & Sendable)
    case unknown(statusCode: Int)

    var isUnavailable: Bool {
        if case .unavailable = self { return true }
        return false
    }

    var isRateLimited: Bool {
        if case .unknown(statusCode: 429) = self { return true }
        return false
    }

    static func fromStatusCode(_ code: Int) -> HTTPError? {
        switch code {
        case 200...299:
            return nil
        case 401:
            return .unauthorized
        case 404:
            return .notFound
        case 451:
            return .unavailable
        case 500...599:
            return .serverError(statusCode: code)
        default:
            if code >= 300 {
                return .unknown(statusCode: code)
            }
            return nil
        }
    }

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .unauthorized:
            return "Unauthorized (401) - check API key"
        case .notFound:
            return "Not found (404)"
        case .unavailable:
            return "Source unavailable (DMCA blocked)"
        case .serverError(let code):
            return "Server error (\(code))"
        case .decodingFailed(let error):
            return "Decode failed: \(error.localizedDescription)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unknown(let code):
            return "HTTP error (\(code))"
        }
    }

    var isRetryable: Bool {
        switch self {
        case .unavailable, .notFound:
            return true
        default:
            return false
        }
    }
}
