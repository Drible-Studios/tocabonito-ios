// Debridflix/Data/Persistence/DownloadRecord.swift
import Foundation
import SwiftData

@Model
final class DownloadRecord: @unchecked Sendable {
    var downloadId: String = ""

    var mediaId: String = ""
    var episodeId: String?
    var seasonNumber: Int?
    var episodeNumber: Int?

    var title: String = ""
    var posterPath: String?
    var backdropPath: String?
    var mediaTypeRaw: String = "movie"

    var quality: String = ""
    var source: String = ""
    var codec: String = ""
    var infoHash: String = ""
    var fileIndex: Int = 0
    var resolverURL: String?

    var stateRaw: String = "queued"
    var pauseReasonRaw: String?
    var progress: Double = 0
    var bytesWritten: Int64 = 0
    var totalBytes: Int64 = 0
    var estimatedBytes: Int64 = 0
    var resumeData: Data?

    var localFilePath: String?
    var fileExtension: String?

    var dateQueued: Date = Date.now
    var dateStarted: Date?
    var dateCompleted: Date?
    var lastProgressUpdate: Date?

    var failureCount: Int = 0
    var lastError: String?
    var resolvedURL: String?
    var resolvedURLExpiry: Date?

    var priorityRaw: Int = 100
    var allowedOnCellular: Bool = false

    var speedBytesPerSecond: Double?

    init(
        downloadId: String,
        mediaId: String,
        episodeId: String?,
        seasonNumber: Int?,
        episodeNumber: Int?,
        title: String,
        posterPath: String?,
        backdropPath: String?,
        mediaTypeRaw: String,
        quality: String,
        source: String,
        codec: String,
        infoHash: String,
        fileIndex: Int,
        resolverURL: String?,
        estimatedBytes: Int64,
        priority: DownloadPriority,
        allowedOnCellular: Bool
    ) {
        self.downloadId = downloadId
        self.mediaId = mediaId
        self.episodeId = episodeId
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.title = title
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.mediaTypeRaw = mediaTypeRaw
        self.quality = quality
        self.source = source
        self.codec = codec
        self.infoHash = infoHash
        self.fileIndex = fileIndex
        self.resolverURL = resolverURL
        self.stateRaw = DownloadState.queued.rawValue
        self.pauseReasonRaw = nil
        self.progress = 0
        self.bytesWritten = 0
        self.totalBytes = 0
        self.estimatedBytes = estimatedBytes
        self.resumeData = nil
        self.localFilePath = nil
        self.fileExtension = nil
        self.dateQueued = Date()
        self.dateStarted = nil
        self.dateCompleted = nil
        self.lastProgressUpdate = nil
        self.failureCount = 0
        self.lastError = nil
        self.resolvedURL = nil
        self.resolvedURLExpiry = nil
        self.priorityRaw = priority.rawValue
        self.allowedOnCellular = allowedOnCellular
        self.speedBytesPerSecond = nil
    }

    var state: DownloadState {
        get { DownloadState(rawValue: stateRaw) ?? .failed }
        set { stateRaw = newValue.rawValue }
    }

    var priority: DownloadPriority {
        get { DownloadPriority(rawValue: priorityRaw) ?? .userInitiated }
        set { priorityRaw = newValue.rawValue }
    }

    var mediaType: MediaType {
        MediaType(rawValue: mediaTypeRaw) ?? .movie
    }

    func toDownloadItem() -> DownloadItem {
        DownloadItem(
            id: downloadId,
            mediaId: mediaId,
            episodeId: episodeId,
            seasonNumber: seasonNumber,
            episodeNumber: episodeNumber,
            title: title,
            posterPath: posterPath,
            backdropPath: backdropPath,
            mediaType: mediaType,
            quality: quality,
            source: source,
            codec: codec,
            state: state,
            progress: progress,
            bytesWritten: bytesWritten,
            totalBytes: totalBytes,
            estimatedBytes: estimatedBytes,
            localFilePath: localFilePath,
            fileExtension: fileExtension,
            dateQueued: dateQueued,
            dateCompleted: dateCompleted,
            failureCount: failureCount,
            lastError: lastError,
            priority: priority,
            allowedOnCellular: allowedOnCellular,
            speedBytesPerSecond: speedBytesPerSecond
        )
    }

    static func from(stream: StreamOption, media: MediaItem, episodeId: String?, seasonNumber: Int?, episodeNumber: Int?, priority: DownloadPriority, allowedOnCellular: Bool) -> DownloadRecord {
        let downloadId = [media.id, episodeId ?? "movie", stream.infoHash].joined(separator: "_")
        let sizeBytes = Self.parseSizeString(stream.size)
        return DownloadRecord(
            downloadId: downloadId,
            mediaId: media.id,
            episodeId: episodeId,
            seasonNumber: seasonNumber,
            episodeNumber: episodeNumber,
            title: media.title,
            posterPath: media.posterPath,
            backdropPath: media.backdropPath,
            mediaTypeRaw: media.mediaType.rawValue,
            quality: stream.quality,
            source: stream.metadata.source ?? "Unknown",
            codec: stream.metadata.codec ?? "Unknown",
            infoHash: stream.infoHash,
            fileIndex: stream.fileIndex,
            resolverURL: stream.resolverURL?.absoluteString,
            estimatedBytes: sizeBytes,
            priority: priority,
            allowedOnCellular: allowedOnCellular
        )
    }

    private static func parseSizeString(_ size: String) -> Int64 {
        let lower = size.lowercased().trimmingCharacters(in: .whitespaces)
        let numericPart = lower.replacingOccurrences(of: "[^0-9.]", with: "", options: .regularExpression)
        guard let value = Double(numericPart) else { return 0 }
        if lower.contains("gb") { return Int64(value * 1_073_741_824) }
        if lower.contains("mb") { return Int64(value * 1_048_576) }
        return Int64(value)
    }
}
