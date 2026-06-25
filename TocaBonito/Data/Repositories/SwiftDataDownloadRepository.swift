// TocaBonito/Data/Repositories/SwiftDataDownloadRepository.swift
import Foundation
import SwiftData

@ModelActor
actor SwiftDataDownloadRepository: DownloadRepository {

    func save(_ record: DownloadRecord) async throws {
        modelContext.insert(record)
        try modelContext.save()
    }

    func get(downloadId: String) async -> DownloadRecord? {
        let descriptor = FetchDescriptor<DownloadRecord>(
            predicate: #Predicate { $0.downloadId == downloadId }
        )
        return try? modelContext.fetch(descriptor).first
    }

    func getByMedia(mediaId: String, episodeId: String?) async -> DownloadRecord? {
        if let episodeId {
            let descriptor = FetchDescriptor<DownloadRecord>(
                predicate: #Predicate { $0.mediaId == mediaId && $0.episodeId == episodeId }
            )
            return try? modelContext.fetch(descriptor).first
        } else {
            let descriptor = FetchDescriptor<DownloadRecord>(
                predicate: #Predicate { $0.mediaId == mediaId && $0.episodeId == nil }
            )
            return try? modelContext.fetch(descriptor).first
        }
    }

    func allActive() async -> [DownloadRecord] {
        let activeStates = [DownloadState.queued.rawValue, DownloadState.resolving.rawValue, DownloadState.downloading.rawValue]
        let descriptor = FetchDescriptor<DownloadRecord>(
            predicate: #Predicate { activeStates.contains($0.stateRaw) },
            sortBy: [SortDescriptor(\.priorityRaw, order: .reverse), SortDescriptor(\.dateQueued)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func allCompleted() async -> [DownloadRecord] {
        let completedRaw = DownloadState.completed.rawValue
        let descriptor = FetchDescriptor<DownloadRecord>(
            predicate: #Predicate { $0.stateRaw == completedRaw },
            sortBy: [SortDescriptor(\.dateCompleted, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func allForMedia(mediaId: String) async -> [DownloadRecord] {
        let descriptor = FetchDescriptor<DownloadRecord>(
            predicate: #Predicate { $0.mediaId == mediaId },
            sortBy: [SortDescriptor(\.seasonNumber), SortDescriptor(\.episodeNumber)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func all() async -> [DownloadRecord] {
        let descriptor = FetchDescriptor<DownloadRecord>(
            sortBy: [SortDescriptor(\.dateQueued, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func delete(downloadId: String) async throws {
        guard let record = record(for: downloadId) else { return }
        modelContext.delete(record)
        try modelContext.save()
    }

    func updateState(downloadId: String, state: DownloadState) async throws {
        guard let record = record(for: downloadId) else { return }
        record.stateRaw = state.rawValue
        if state == .downloading { record.dateStarted = Date() }
        if state == .completed { record.dateCompleted = Date() }
        try modelContext.save()
    }

    func updateProgress(downloadId: String, progress: Double, bytesWritten: Int64, speed: Double) async throws {
        guard let record = record(for: downloadId) else { return }
        record.progress = progress
        record.bytesWritten = bytesWritten
        record.speedBytesPerSecond = speed
        record.lastProgressUpdate = Date()
        try modelContext.save()
    }

    func updateError(downloadId: String, failureCount: Int, lastError: String?) async throws {
        guard let record = record(for: downloadId) else { return }
        record.failureCount = failureCount
        record.lastError = lastError
        try modelContext.save()
    }

    func updateLocalPath(downloadId: String, localFilePath: String) async throws {
        guard let record = record(for: downloadId) else { return }
        record.localFilePath = localFilePath
        try modelContext.save()
    }

    private func record(for downloadId: String) -> DownloadRecord? {
        let descriptor = FetchDescriptor<DownloadRecord>(
            predicate: #Predicate { $0.downloadId == downloadId }
        )
        return try? modelContext.fetch(descriptor).first
    }

    func totalStorageUsed() async -> Int64 {
        let completedRaw = DownloadState.completed.rawValue
        let descriptor = FetchDescriptor<DownloadRecord>(
            predicate: #Predicate { $0.stateRaw == completedRaw }
        )
        let records = (try? modelContext.fetch(descriptor)) ?? []
        return records.reduce(0) { $0 + $1.totalBytes }
    }
}
