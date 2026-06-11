import Foundation

final class RealDebridClient: Sendable {
    private let httpClient: HTTPClient
    private let apiKey: String
    private let baseURL = "https://api.real-debrid.com/rest/1.0"

    init(apiKey: String, httpClient: HTTPClient = HTTPClient()) {
        self.apiKey = apiKey
        self.httpClient = httpClient
    }

    private var authHeaders: [String: String] {
        ["Authorization": "Bearer \(apiKey)"]
    }

    func validateUser() async throws -> RDUserResponse {
        guard let url = URL(string: "\(baseURL)/user") else {
            throw HTTPError.invalidURL
        }
        return try await httpClient.get(url: url, headers: authHeaders)
    }

    func resolveStream(infoHash: String, fileIndex: Int) async throws -> StreamLink {
        // Step 1: Add magnet
        let magnetLink = "magnet:?xt=urn:btih:\(infoHash)"
        let addMagnetResponse = try await addMagnet(magnetLink: magnetLink)

        // Step 2: Select files
        try await selectFiles(torrentId: addMagnetResponse.id, fileIndex: fileIndex)

        // Step 3: Get torrent info and check if cached
        let torrentInfo = try await getTorrentInfo(torrentId: addMagnetResponse.id)

        guard torrentInfo.isCached, let link = torrentInfo.links.first else {
            throw RealDebridError.notCached
        }

        // Step 4: Unrestrict link
        let unrestrictResponse = try await unrestrictLink(link: link)

        guard let downloadURL = unrestrictResponse.downloadURL else {
            throw RealDebridError.noDownloadURL
        }

        // Step 5: Try to get transcode (HLS) URL
        let hlsURL = try? await getTranscodeURL(fileId: unrestrictResponse.id)

        return StreamLink(
            id: unrestrictResponse.id,
            fileName: unrestrictResponse.filename,
            fileSize: unrestrictResponse.filesize,
            hlsURL: hlsURL,
            directURL: downloadURL,
            quality: .full
        )
    }

    private func addMagnet(magnetLink: String) async throws -> RDAddMagnetResponse {
        guard let url = URL(string: "\(baseURL)/torrents/addMagnet") else {
            throw HTTPError.invalidURL
        }
        return try await httpClient.post(
            url: url,
            formData: ["magnet": magnetLink],
            headers: authHeaders
        )
    }

    private func selectFiles(torrentId: String, fileIndex: Int) async throws {
        guard let url = URL(string: "\(baseURL)/torrents/selectFiles/\(torrentId)") else {
            throw HTTPError.invalidURL
        }
        try await httpClient.postNoContent(
            url: url,
            formData: ["files": "\(fileIndex)"],
            headers: authHeaders
        )
    }

    private func getTorrentInfo(torrentId: String) async throws -> RDTorrentInfo {
        guard let url = URL(string: "\(baseURL)/torrents/info/\(torrentId)") else {
            throw HTTPError.invalidURL
        }
        return try await httpClient.get(url: url, headers: authHeaders)
    }

    private func unrestrictLink(link: String) async throws -> RDUnrestrictResponse {
        guard let url = URL(string: "\(baseURL)/unrestrict/link") else {
            throw HTTPError.invalidURL
        }
        return try await httpClient.post(
            url: url,
            formData: ["link": link],
            headers: authHeaders
        )
    }

    private func getTranscodeURL(fileId: String) async throws -> URL? {
        guard let url = URL(string: "\(baseURL)/streaming/transcode/\(fileId)") else {
            throw HTTPError.invalidURL
        }
        let response: RDTranscodeResponse = try await httpClient.get(url: url, headers: authHeaders)
        return response.hlsURL
    }
}

enum RealDebridError: Error, Sendable {
    case notCached
    case noDownloadURL
}
