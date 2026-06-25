// TocaBonito/Mocks/MockDownloadRepository.swift
import Foundation

actor MockDownloadRepository: DownloadRepository {
    var records: [String: DownloadRecord] = [:]

    func save(_ record: DownloadRecord) async throws {
        records[record.downloadId] = record
    }

    func get(downloadId: String) async -> DownloadRecord? {
        records[downloadId]
    }

    func getByMedia(mediaId: String, episodeId: String?) async -> DownloadRecord? {
        records.values.first { $0.mediaId == mediaId && $0.episodeId == episodeId }
    }

    func allActive() async -> [DownloadRecord] {
        let activeStates: Set<String> = [DownloadState.queued.rawValue, DownloadState.resolving.rawValue, DownloadState.downloading.rawValue]
        return records.values.filter { activeStates.contains($0.stateRaw) }
    }

    func allCompleted() async -> [DownloadRecord] {
        records.values.filter { $0.stateRaw == DownloadState.completed.rawValue }
    }

    func allForMedia(mediaId: String) async -> [DownloadRecord] {
        records.values.filter { $0.mediaId == mediaId }
    }

    func all() async -> [DownloadRecord] {
        Array(records.values)
    }

    func delete(downloadId: String) async throws {
        records.removeValue(forKey: downloadId)
    }

    func updateState(downloadId: String, state: DownloadState) async throws {
        records[downloadId]?.stateRaw = state.rawValue
    }

    func updateProgress(downloadId: String, progress: Double, bytesWritten: Int64, speed: Double) async throws {
        records[downloadId]?.progress = progress
        records[downloadId]?.bytesWritten = bytesWritten
        records[downloadId]?.speedBytesPerSecond = speed
    }

    func updateError(downloadId: String, failureCount: Int, lastError: String?) async throws {
        records[downloadId]?.failureCount = failureCount
        records[downloadId]?.lastError = lastError
    }

    func updateLocalPath(downloadId: String, localFilePath: String) async throws {
        records[downloadId]?.localFilePath = localFilePath
    }

    func totalStorageUsed() async -> Int64 {
        records.values.filter { $0.stateRaw == DownloadState.completed.rawValue }.reduce(0) { $0 + $1.totalBytes }
    }
}
