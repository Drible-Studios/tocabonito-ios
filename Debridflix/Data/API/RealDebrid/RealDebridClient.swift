import Foundation
import os

private let logger = Logger(subsystem: "com.debridflix", category: "RealDebrid")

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
        logger.info("🔓 resolveStream: hash=\(infoHash) fileIndex=\(fileIndex)")

        // Step 1: Add magnet
        let magnetLink = "magnet:?xt=urn:btih:\(infoHash)"
        let addMagnetResponse = try await addMagnet(magnetLink: magnetLink)
        logger.info("🔓 Step 1 OK: torrentId=\(addMagnetResponse.id)")

        // Step 2: Get torrent info to find video file
        let preInfo = try await getTorrentInfo(torrentId: addMagnetResponse.id)
        logger.info("🔓 Step 2: status=\(preInfo.status) files=\(preInfo.files?.count ?? 0)")

        // Step 3: Select only the video file
        let videoFileId = findVideoFileId(in: preInfo.files, fileIndex: fileIndex)
        logger.info("🔓 Step 3: selecting fileId=\(videoFileId)")
        try await selectFiles(torrentId: addMagnetResponse.id, fileId: videoFileId)
        logger.info("🔓 Step 3 OK: file selected")

        // Step 4: Get torrent info again (now with links)
        let torrentInfo = try await getTorrentInfo(torrentId: addMagnetResponse.id)
        logger.info("🔓 Step 4: status=\(torrentInfo.status) progress=\(torrentInfo.progress ?? -1) links=\(torrentInfo.links.count)")

        guard torrentInfo.isCached, let link = torrentInfo.links.first else {
            logger.error("🔓 FAILED: not cached (status=\(torrentInfo.status))")
            throw RealDebridError.notCached
        }
        logger.info("🔓 Step 4 OK: link=\(link)")

        // Step 5: Unrestrict link
        let unrestrictResponse = try await unrestrictLink(link: link)
        logger.info("🔓 Step 5 OK: download=\(unrestrictResponse.download)")

        guard let downloadURL = unrestrictResponse.downloadURL else {
            logger.error("🔓 FAILED: no download URL from unrestrict")
            throw RealDebridError.noDownloadURL
        }

        // Step 6: Try to get transcode (HLS) URL
        var hlsURL: URL?
        do {
            hlsURL = try await getTranscodeURL(fileId: unrestrictResponse.id)
        } catch {
            logger.warning("🔓 Step 6 transcode failed (non-fatal): \(error)")
        }
        logger.info("🔓 Step 6: hlsURL=\(hlsURL?.absoluteString ?? "nil")")

        return StreamLink(
            id: unrestrictResponse.id,
            fileName: unrestrictResponse.filename,
            fileSize: unrestrictResponse.filesize,
            hlsURL: hlsURL,
            directURL: downloadURL,
            quality: .full
        )
    }

    private static let videoExtensions: Set<String> = ["mkv", "mp4", "avi", "mov", "wmv", "m4v", "ts", "webm"]

    private func findVideoFileId(in files: [RDTorrentInfo.RDFile]?, fileIndex: Int) -> String {
        guard let files, !files.isEmpty else { return "all" }
        let videoFiles = files.filter { file in
            let ext = (file.path as NSString).pathExtension.lowercased()
            return Self.videoExtensions.contains(ext)
        }
        logger.info("🔓 findVideoFile: \(files.count) total, \(videoFiles.count) video files")
        if let largest = videoFiles.max(by: { $0.bytes < $1.bytes }) {
            logger.info("🔓 findVideoFile: picked id=\(largest.id) (\(largest.bytes) bytes) \(largest.path)")
            return "\(largest.id)"
        }
        if let largest = files.max(by: { $0.bytes < $1.bytes }) {
            logger.info("🔓 findVideoFile: no video ext found, using largest id=\(largest.id)")
            return "\(largest.id)"
        }
        return "all"
    }

    private func addMagnet(magnetLink: String) async throws -> RDAddMagnetResponse {
        guard let url = URL(string: "\(baseURL)/torrents/addMagnet") else {
            throw HTTPError.invalidURL
        }
        logger.info("🔓 addMagnet: \(magnetLink)")
        return try await httpClient.post(
            url: url,
            formData: ["magnet": magnetLink],
            headers: authHeaders
        )
    }

    private func selectFiles(torrentId: String, fileId: String) async throws {
        guard let url = URL(string: "\(baseURL)/torrents/selectFiles/\(torrentId)") else {
            throw HTTPError.invalidURL
        }
        logger.info("🔓 selectFiles: torrentId=\(torrentId) files=\(fileId)")
        try await httpClient.postNoContent(
            url: url,
            formData: ["files": fileId],
            headers: authHeaders
        )
    }

    private func getTorrentInfo(torrentId: String) async throws -> RDTorrentInfo {
        guard let url = URL(string: "\(baseURL)/torrents/info/\(torrentId)") else {
            throw HTTPError.invalidURL
        }
        logger.info("🔓 getTorrentInfo: \(torrentId)")
        return try await httpClient.get(url: url, headers: authHeaders)
    }

    private func unrestrictLink(link: String) async throws -> RDUnrestrictResponse {
        guard let url = URL(string: "\(baseURL)/unrestrict/link") else {
            throw HTTPError.invalidURL
        }
        logger.info("🔓 unrestrictLink: \(link)")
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
        logger.info("🔓 getTranscodeURL: fileId=\(fileId)")
        let data = try await httpClient.getRaw(url: url, headers: authHeaders)
        let body = String(data: data, encoding: .utf8) ?? ""
        logger.info("🔓 transcode raw response: \(body)")

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            logger.error("🔓 transcode: failed to parse JSON")
            return nil
        }

        // Prefer HLS (same format as Apple sample that works)
        if let apple = json["apple"] as? [String: Any],
           let fullURL = apple["full"] as? String,
           let url = URL(string: fullURL) {
            logger.info("🔓 transcode: using apple/HLS = \(fullURL)")
            return url
        }

        // Fallback to liveMP4
        if let liveMP4 = json["liveMP4"] as? [String: Any],
           let fullURL = liveMP4["full"] as? String,
           let url = URL(string: fullURL) {
            logger.info("🔓 transcode: using liveMP4 = \(fullURL)")
            return url
        }

        logger.warning("🔓 transcode: no transcode URL found in response")
        return nil
    }
}

enum RealDebridError: LocalizedError, Sendable {
    case notCached
    case noDownloadURL

    var errorDescription: String? {
        switch self {
        case .notCached:
            return "Torrent not cached on Real-Debrid (status != downloaded)"
        case .noDownloadURL:
            return "Real-Debrid unrestrict returned no download URL"
        }
    }
}
