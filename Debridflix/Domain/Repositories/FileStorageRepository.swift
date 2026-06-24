// Debridflix/Domain/Repositories/FileStorageRepository.swift
import Foundation

protocol FileStorageRepository: Sendable {
    func allocate(downloadId: String, mediaId: String, episodeId: String?, ext: String) -> URL
    func moveToFinal(from tempURL: URL, to finalURL: URL) throws
    func delete(at fileURL: URL) throws
    func fileExists(at fileURL: URL) -> Bool
    func totalUsedBytes() -> Int64
    func deviceFreeSpace() -> Int64
}
