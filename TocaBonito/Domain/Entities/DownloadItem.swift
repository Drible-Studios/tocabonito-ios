// TocaBonito/Domain/Entities/DownloadItem.swift
import Foundation

struct DownloadItem: Sendable, Identifiable {
    let id: String
    let mediaId: String
    let episodeId: String?
    let seasonNumber: Int?
    let episodeNumber: Int?
    let title: String
    let posterPath: String?
    let backdropPath: String?
    let mediaType: MediaType
    let quality: String
    let source: String
    let codec: String
    let state: DownloadState
    let progress: Double
    let bytesWritten: Int64
    let totalBytes: Int64
    let estimatedBytes: Int64
    let localFilePath: String?
    let fileExtension: String?
    let dateQueued: Date
    let dateCompleted: Date?
    let failureCount: Int
    let lastError: String?
    let priority: DownloadPriority
    let allowedOnCellular: Bool
    let speedBytesPerSecond: Double?

    var isActive: Bool {
        state == .queued || state == .resolving || state == .downloading
    }

    var isTerminal: Bool {
        state == .completed || state == .cancelled
    }

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: totalBytes > 0 ? totalBytes : estimatedBytes, countStyle: .file)
    }

    var formattedSpeed: String? {
        guard let speed = speedBytesPerSecond, speed > 0 else { return nil }
        return ByteCountFormatter.string(fromByteCount: Int64(speed), countStyle: .file) + "/s"
    }

    var estimatedTimeRemaining: TimeInterval? {
        guard let speed = speedBytesPerSecond, speed > 0, totalBytes > 0 else { return nil }
        let remaining = Double(totalBytes - bytesWritten)
        return remaining / speed
    }
}

struct DownloadProgress: Sendable {
    let downloadId: String
    let progress: Double
    let bytesWritten: Int64
    let totalBytes: Int64
    let speed: Double
}
