// Debridflix/Mocks/MockFileStorageRepository.swift
import Foundation

final class MockFileStorageRepository: FileStorageRepository, @unchecked Sendable {
    var allocatedURLs: [String: URL] = [:]
    var existingFiles: Set<String> = []
    var usedBytes: Int64 = 0
    var freeSpace: Int64 = 100_000_000_000

    func allocate(downloadId: String, mediaId: String, episodeId: String?, ext: String) -> URL {
        let url = URL(fileURLWithPath: "/tmp/mock/\(mediaId)/\(episodeId ?? "movie")/video.\(ext)")
        allocatedURLs[downloadId] = url
        return url
    }

    func moveToFinal(from tempURL: URL, to finalURL: URL) throws {
        existingFiles.insert(finalURL.path)
    }

    func delete(at fileURL: URL) throws {
        existingFiles.remove(fileURL.path)
    }

    func fileExists(at fileURL: URL) -> Bool {
        existingFiles.contains(fileURL.path)
    }

    func totalUsedBytes() -> Int64 { usedBytes }
    func deviceFreeSpace() -> Int64 { freeSpace }
}
