// Debridflix/Data/Downloads/DownloadManager.swift
import Foundation
import os

private let logger = Logger(subsystem: "com.debridflix", category: "DownloadManager")

actor DownloadManager {
    static let sessionIdentifier = "com.jeffujioka.Debridflix.downloads"
    static let maxConcurrent = 3

    private let downloadRepo: any DownloadRepository
    private let fileStorage: any FileStorageRepository
    private let verifier: any IntegrityVerifier
    private let networkObserver: NetworkObserver
    private let rateLimiter: RDRateLimiter
    private var circuitBreaker = CircuitBreaker(threshold: 3, cooldown: 60)

    private var streamRepo: (any StreamRepository)?
    private var urlSession: URLSession?
    private var sessionDelegate: DownloadSessionDelegate?
    private var activeTaskCount = 0
    private var isStreaming = false
    private var progressContinuations: [String: AsyncStream<DownloadProgress>.Continuation] = [:]

    init(
        downloadRepo: any DownloadRepository,
        fileStorage: any FileStorageRepository,
        verifier: any IntegrityVerifier,
        networkObserver: NetworkObserver,
        rateLimiter: RDRateLimiter
    ) {
        self.downloadRepo = downloadRepo
        self.fileStorage = fileStorage
        self.verifier = verifier
        self.networkObserver = networkObserver
        self.rateLimiter = rateLimiter
    }

    // MARK: - Session Setup

    func setupSession(streamRepo: any StreamRepository) {
        self.streamRepo = streamRepo
        let delegate = DownloadSessionDelegate(
            fileStorage: fileStorage,
            onProgress: { [weak self] id, written, total in
                guard let self else { return }
                Task { await self.handleProgress(downloadId: id, bytesWritten: written, totalBytes: total) }
            },
            onComplete: { [weak self] id, fileURL in
                guard let self else { return }
                Task { await self.handleTransferComplete(downloadId: id, fileURL: fileURL) }
            },
            onError: { [weak self] id, error, statusCode in
                guard let self else { return }
                Task { await self.handleTransferError(downloadId: id, error: error, statusCode: statusCode) }
            }
        )
        self.sessionDelegate = delegate

        let config = URLSessionConfiguration.background(withIdentifier: Self.sessionIdentifier)
        config.isDiscretionary = false
        config.sessionSendsLaunchEvents = true
        config.allowsCellularAccess = true
        self.urlSession = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
    }

    // MARK: - Public API

    func enqueue(record: DownloadRecord) async throws {
        try await downloadRepo.save(record)
        await processQueue()
    }

    func pause(downloadId: String) async throws {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        try DownloadStateMachine.transition(from: record.state, to: .paused)
        // Cancel task and capture resume data
        try await downloadRepo.updateState(downloadId: downloadId, state: .paused)
        if record.state == .resolving || record.state == .downloading {
            activeTaskCount = max(0, activeTaskCount - 1)
        }
        await processQueue()
    }

    func resume(downloadId: String) async throws {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        try DownloadStateMachine.transition(from: record.state, to: .queued)
        try await downloadRepo.updateState(downloadId: downloadId, state: .queued)
        await processQueue()
    }

    func cancel(downloadId: String) async throws {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        if record.state != .completed && record.state != .cancelled {
            try await downloadRepo.updateState(downloadId: downloadId, state: .cancelled)
            if let path = record.localFilePath {
                let url = URL(fileURLWithPath: path)
                try? fileStorage.delete(at: url)
            }
            if record.state == .resolving || record.state == .downloading || record.state == .paused {
                activeTaskCount = max(0, activeTaskCount - 1)
            }
            try await downloadRepo.delete(downloadId: downloadId)
            await processQueue()
        }
    }

    func remove(downloadId: String) async throws {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        if let path = record.localFilePath {
            let url = URL(fileURLWithPath: path)
            try? fileStorage.delete(at: url)
        }
        try await downloadRepo.delete(downloadId: downloadId)
    }

    func retry(downloadId: String) async throws {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        try DownloadStateMachine.transition(from: record.state, to: .queued)
        try await downloadRepo.updateError(downloadId: downloadId, failureCount: 0, lastError: nil)
        try await downloadRepo.updateState(downloadId: downloadId, state: .queued)
        await processQueue()
    }

    func handleStalledRecords() async {
        let all = await downloadRepo.all()
        var resetCount = 0
        for record in all where record.state == .resolving {
            try? await downloadRepo.updateState(downloadId: record.downloadId, state: .queued)
            resetCount += 1
        }
        // Reset .downloading records that have no active URLSession task
        let activeTasks = activeTaskCount
        if activeTasks == 0 {
            for record in all where record.state == .downloading {
                try? await downloadRepo.updateState(downloadId: record.downloadId, state: .queued)
                resetCount += 1
            }
        }
        if resetCount > 0 {
            logger.info("⬇️ Reset \(resetCount) stalled records to queued")
            await processQueue()
        }
    }

    func reconnectBackgroundSession() async {
        guard let session = urlSession, let delegate = sessionDelegate else { return }
        let (_, _, downloadTasks) = await session.tasks
        activeTaskCount = downloadTasks.count
        logger.info("⬇️ reconnect: found \(downloadTasks.count) active background tasks")

        let downloadingRecords = await downloadRepo.allActive().filter { $0.state == .downloading }
        for task in downloadTasks {
            if let desc = task.taskDescription, !desc.isEmpty {
                // New format: taskDescription IS the downloadId
                if downloadingRecords.contains(where: { $0.downloadId == desc }) {
                    delegate.registerTask(task as! URLSessionDownloadTask, downloadId: desc)
                    logger.info("⬇️ reconnect: matched task to \(desc)")
                } else {
                    // Old format: taskDescription was "mediaId|episodeId"
                    let parts = desc.split(separator: "|").map(String.init)
                    let mediaId = parts.first ?? ""
                    if let record = downloadingRecords.first(where: { $0.mediaId == mediaId }) {
                        delegate.registerTask(task as! URLSessionDownloadTask, downloadId: record.downloadId)
                        logger.info("⬇️ reconnect: matched old-format task to \(record.downloadId)")
                    }
                }
            }
        }
    }

    func updateStreamingState(isStreaming: Bool) async {
        self.isStreaming = isStreaming
    }

    func allDownloads() async -> [DownloadItem] {
        await downloadRepo.all().map { $0.toDownloadItem() }
    }

    func availableStorage(storageLimit: Int64) async -> Int64 {
        let used = await downloadRepo.totalStorageUsed()
        let limitRemaining = storageLimit - used
        let deviceFree = fileStorage.deviceFreeSpace() - 1_073_741_824 // 1GB buffer
        return min(limitRemaining, deviceFree)
    }

    func progressStream(for downloadId: String) -> AsyncStream<DownloadProgress> {
        AsyncStream { continuation in
            progressContinuations[downloadId] = continuation
            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                Task { await self.removeProgressContinuation(downloadId: downloadId) }
            }
        }
    }

    // MARK: - Private

    private var effectiveMaxConcurrent: Int {
        isStreaming ? 1 : Self.maxConcurrent
    }

    private func processQueue() async {
        guard streamRepo != nil, urlSession != nil else { return }
        guard activeTaskCount < effectiveMaxConcurrent else { return }
        let active = await downloadRepo.allActive()
        let queued = active.filter { $0.state == .queued }
            .sorted { $0.priorityRaw > $1.priorityRaw }

        for record in queued {
            guard activeTaskCount < effectiveMaxConcurrent else { break }
            activeTaskCount += 1
            Task { await startDownload(record: record) }
        }
    }

    private func startDownload(record: DownloadRecord) async {
        let downloadId = record.downloadId
        logger.info("⬇️ startDownload: \(downloadId)")
        try? await downloadRepo.updateState(downloadId: downloadId, state: .resolving)

        guard let streamRepo else {
            logger.error("⬇️ streamRepo not configured")
            try? await downloadRepo.updateError(downloadId: downloadId, failureCount: record.failureCount + 1, lastError: "Stream repository not configured")
            try? await downloadRepo.updateState(downloadId: downloadId, state: .failed)
            activeTaskCount = max(0, activeTaskCount - 1)
            return
        }

        guard circuitBreaker.shouldAllow() else {
            logger.warning("⬇️ circuit breaker open, failing \(downloadId)")
            try? await downloadRepo.updateError(downloadId: downloadId, failureCount: record.failureCount + 1, lastError: "Too many failures, try again later")
            try? await downloadRepo.updateState(downloadId: downloadId, state: .failed)
            activeTaskCount = max(0, activeTaskCount - 1)
            return
        }

        do {
            await rateLimiter.acquire()

            let streamOption = StreamOption(
                title: record.title,
                quality: record.quality,
                size: "\(record.estimatedBytes)",
                infoHash: record.infoHash,
                fileIndex: record.fileIndex,
                resolverURL: record.resolverURL.flatMap { URL(string: $0) }
            )

            let link = try await streamRepo.resolveStream(option: streamOption)
            logger.info("⬇️ resolved \(downloadId) → \(link.directURL.absoluteString)")

            guard let session = urlSession, let delegate = sessionDelegate else {
                logger.error("⬇️ URLSession not configured")
                try? await downloadRepo.updateState(downloadId: downloadId, state: .failed)
                activeTaskCount = max(0, activeTaskCount - 1)
                return
            }

            let task = session.downloadTask(with: link.directURL)
            task.taskDescription = downloadId
            delegate.registerTask(task, downloadId: downloadId)

            try? await downloadRepo.updateState(downloadId: downloadId, state: .downloading)
            task.resume()
            logger.info("⬇️ download started for \(downloadId)")
            circuitBreaker.recordSuccess()
        } catch {
            logger.error("⬇️ resolve failed for \(downloadId): \(error.localizedDescription)")
            circuitBreaker.recordFailure()
            let newCount = record.failureCount + 1
            try? await downloadRepo.updateError(downloadId: downloadId, failureCount: newCount, lastError: error.localizedDescription)
            if newCount >= 3 {
                try? await downloadRepo.updateState(downloadId: downloadId, state: .failed)
            } else {
                try? await downloadRepo.updateState(downloadId: downloadId, state: .queued)
            }
            activeTaskCount = max(0, activeTaskCount - 1)
            await processQueue()
        }
    }

    private func handleProgress(downloadId: String, bytesWritten: Int64, totalBytes: Int64) {
        let progress = totalBytes > 0 ? Double(bytesWritten) / Double(totalBytes) : 0
        let speed = 0.0 // TODO: calculate from rolling window
        Task { try? await downloadRepo.updateProgress(downloadId: downloadId, progress: progress, bytesWritten: bytesWritten, speed: speed) }
        progressContinuations[downloadId]?.yield(DownloadProgress(downloadId: downloadId, progress: progress, bytesWritten: bytesWritten, totalBytes: totalBytes, speed: speed))
    }

    private func handleTransferComplete(downloadId: String, fileURL: URL) async {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        try? await downloadRepo.updateState(downloadId: downloadId, state: .verifying)

        let result = await verifier.verify(fileURL: fileURL, expectedSize: record.totalBytes, fileExtension: record.fileExtension ?? "mkv")
        switch result {
        case .valid:
            try? await downloadRepo.updateLocalPath(downloadId: downloadId, localFilePath: fileURL.path)
            try? await downloadRepo.updateState(downloadId: downloadId, state: .completed)
        case .corrupted(let reason):
            try? fileStorage.delete(at: fileURL)
            let updatedFailureCount = (record.failureCount) + 1
            try? await downloadRepo.updateError(downloadId: downloadId, failureCount: updatedFailureCount, lastError: reason)
            try? await downloadRepo.updateState(downloadId: downloadId, state: .failed)
        }
        activeTaskCount = max(0, activeTaskCount - 1)
        await processQueue()
    }

    private func handleTransferError(downloadId: String, error: Error?, statusCode: Int?) async {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }

        if let statusCode, [403, 410].contains(statusCode) {
            // Link expired — re-resolve
            circuitBreaker.recordFailure()
            try? await downloadRepo.updateState(downloadId: downloadId, state: .queued)
        } else {
            let updatedFailureCount = record.failureCount + 1
            let errorMsg = error?.localizedDescription ?? "Unknown error"
            try? await downloadRepo.updateError(downloadId: downloadId, failureCount: updatedFailureCount, lastError: errorMsg)
            if updatedFailureCount >= 3 {
                try? await downloadRepo.updateState(downloadId: downloadId, state: .failed)
            } else {
                try? await downloadRepo.updateState(downloadId: downloadId, state: .queued)
            }
        }
        activeTaskCount = max(0, activeTaskCount - 1)
        await processQueue()
    }

    private func setActiveTaskCount(_ count: Int) {
        activeTaskCount = count
    }

    private func removeProgressContinuation(downloadId: String) {
        progressContinuations.removeValue(forKey: downloadId)
    }
}
