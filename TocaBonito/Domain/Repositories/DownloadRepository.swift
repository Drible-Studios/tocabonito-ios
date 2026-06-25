// TocaBonito/Domain/Repositories/DownloadRepository.swift
import Foundation

protocol DownloadRepository: Sendable {
    func save(_ record: DownloadRecord) async throws
    func get(downloadId: String) async -> DownloadRecord?
    func getByMedia(mediaId: String, episodeId: String?) async -> DownloadRecord?
    func allActive() async -> [DownloadRecord]
    func allCompleted() async -> [DownloadRecord]
    func allForMedia(mediaId: String) async -> [DownloadRecord]
    func all() async -> [DownloadRecord]
    func delete(downloadId: String) async throws
    func updateState(downloadId: String, state: DownloadState) async throws
    func updateProgress(downloadId: String, progress: Double, bytesWritten: Int64, speed: Double) async throws
    func updateError(downloadId: String, failureCount: Int, lastError: String?) async throws
    func updateLocalPath(downloadId: String, localFilePath: String) async throws
    func totalStorageUsed() async -> Int64
}
