import Foundation
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "HTTP")

final class HTTPClient: Sendable {
    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared) {
        self.session = session
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder
    }

    func get<T: Decodable & Sendable>(url: URL, headers: [String: String] = [:]) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        return try await perform(request)
    }

    func getRaw(url: URL, headers: [String: String] = [:]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        let urlStr = request.url?.absoluteString ?? "?"
        logger.info("⚡ GET (raw) \(urlStr)")
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            logger.error("⚡ NETWORK ERROR (raw) \(urlStr): \(error.localizedDescription)")
            throw HTTPError.networkError(error)
        }
        guard let httpResponse = response as? HTTPURLResponse else {
            throw HTTPError.unknown(statusCode: 0)
        }
        logger.info("⚡ \(httpResponse.statusCode) (raw) \(urlStr) (\(data.count) bytes)")
        if httpResponse.statusCode >= 400 {
            if let body = String(data: data.prefix(500), encoding: .utf8) {
                logger.error("⚡ ERROR BODY (raw): \(body)")
            }
        }
        if let error = HTTPError.fromStatusCode(httpResponse.statusCode) {
            throw error
        }
        return data
    }

    func post<Body: Encodable & Sendable, T: Decodable & Sendable>(
        url: URL,
        body: Body,
        headers: [String: String] = [:]
    ) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        request.httpBody = try encoder.encode(body)
        return try await perform(request)
    }

    func post<T: Decodable & Sendable>(
        url: URL,
        formData: [String: String],
        headers: [String: String] = [:]
    ) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        let allowedCharacters = CharacterSet.urlQueryAllowed.subtracting(.init(charactersIn: "+&="))
        let bodyString = formData.map { key, value in
            let encodedKey = key.addingPercentEncoding(withAllowedCharacters: allowedCharacters) ?? key
            let encodedValue = value.addingPercentEncoding(withAllowedCharacters: allowedCharacters) ?? value
            return "\(encodedKey)=\(encodedValue)"
        }.joined(separator: "&")
        request.httpBody = bodyString.data(using: .utf8)
        return try await perform(request)
    }

    func postNoContent(
        url: URL,
        formData: [String: String] = [:],
        headers: [String: String] = [:]
    ) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        if !formData.isEmpty {
            let allowedCharacters = CharacterSet.urlQueryAllowed.subtracting(.init(charactersIn: "+&="))
            let bodyString = formData.map { key, value in
                let encodedKey = key.addingPercentEncoding(withAllowedCharacters: allowedCharacters) ?? key
                let encodedValue = value.addingPercentEncoding(withAllowedCharacters: allowedCharacters) ?? value
                return "\(encodedKey)=\(encodedValue)"
            }.joined(separator: "&")
            request.httpBody = bodyString.data(using: .utf8)
        }

        let urlStr = url.absoluteString
        logger.info("⚡ POST (noContent) \(urlStr) body=\(String(data: request.httpBody ?? Data(), encoding: .utf8) ?? "")")

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw HTTPError.unknown(statusCode: 0)
        }

        logger.info("⚡ \(httpResponse.statusCode) (noContent) \(urlStr)")

        if httpResponse.statusCode >= 400 {
            if let body = String(data: data.prefix(500), encoding: .utf8) {
                logger.error("⚡ ERROR BODY (noContent): \(body)")
            }
        }

        if let error = HTTPError.fromStatusCode(httpResponse.statusCode) {
            throw error
        }
    }

    func resolveRedirect(url: URL) async throws -> URL {
        let noRedirectConfig = URLSessionConfiguration.default
        let noRedirectSession = URLSession(configuration: noRedirectConfig, delegate: RedirectBlocker.shared, delegateQueue: nil)

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        logger.info("⚡ RESOLVE \(url.absoluteString)")

        let (_, response) = try await noRedirectSession.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw HTTPError.unknown(statusCode: 0)
        }

        if (300...399).contains(httpResponse.statusCode),
           let location = httpResponse.value(forHTTPHeaderField: "Location"),
           let redirectURL = URL(string: location) {
            logger.info("⚡ RESOLVED → \(redirectURL.absoluteString)")
            return redirectURL
        }

        if httpResponse.statusCode == 200,
           let finalURL = httpResponse.url {
            logger.info("⚡ RESOLVED (200, no redirect) → \(finalURL.absoluteString)")
            return finalURL
        }

        logger.error("⚡ RESOLVE FAILED: status=\(httpResponse.statusCode)")
        if let error = HTTPError.fromStatusCode(httpResponse.statusCode) {
            throw error
        }
        throw HTTPError.unknown(statusCode: httpResponse.statusCode)
    }

    private func perform<T: Decodable & Sendable>(_ request: URLRequest) async throws -> T {
        let url = request.url?.absoluteString ?? "?"
        logger.info("⚡ \(request.httpMethod ?? "?") \(url)")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            logger.error("⚡ NETWORK ERROR \(url): \(error.localizedDescription)")
            throw HTTPError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw HTTPError.unknown(statusCode: 0)
        }

        logger.info("⚡ \(httpResponse.statusCode) \(url) (\(data.count) bytes)")

        if httpResponse.statusCode >= 400 {
            if let body = String(data: data.prefix(500), encoding: .utf8) {
                logger.error("⚡ ERROR BODY: \(body)")
            }
        }

        if let error = HTTPError.fromStatusCode(httpResponse.statusCode) {
            throw error
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            if let body = String(data: data.prefix(1000), encoding: .utf8) {
                logger.error("⚡ DECODE FAILED for \(url). Body: \(body)")
            }
            throw HTTPError.decodingFailed(error)
        }
    }
}

private final class RedirectBlocker: NSObject, URLSessionTaskDelegate, Sendable {
    static let shared = RedirectBlocker()

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest) async -> URLRequest? {
        nil
    }
}
