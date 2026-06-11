import Foundation

enum HTTPError: Error, Sendable {
    case invalidURL
    case unauthorized
    case notFound
    case serverError(statusCode: Int)
    case decodingFailed(Error)
    case networkError(Error)
    case unknown(statusCode: Int)

    static func fromStatusCode(_ code: Int) -> HTTPError? {
        switch code {
        case 200...299:
            return nil
        case 401:
            return .unauthorized
        case 404:
            return .notFound
        case 500...599:
            return .serverError(statusCode: code)
        default:
            return .unknown(statusCode: code)
        }
    }
}
