// Debridflix/Data/Downloads/DownloadManager.swift
import Foundation

actor DownloadManager {
    static let sessionIdentifier = "com.jeffujioka.Debridflix.downloads"
    static let maxConcurrent = 3

    private let downloadRepo: any DownloadRepository
    private let fileStorage: any FileStorageRepository
    private let verifier: any IntegrityVerifier
    private let networkObserver: NetworkObserver
    private let rateLimiter: RDRateLimiter
    private var circuitBreaker = CircuitBreaker(threshold: 3, cooldown: 60)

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

    func retry(downloadId: String) async throws {
        guard let record = await downloadRepo.get(downloadId: downloadId) else { return }
        try DownloadStateMachine.transition(from: record.state, to: .queued)
        try await downloadRepo.updateError(downloadId: downloadId, failureCount: 0, lastError: nil)
        try await downloadRepo.updateState(downloadId: downloadId, state: .queued)
        await processQueue()
    }

    func handleStalledRecords() async {
        let all = await downloadRepo.all()
        for record in all where record.state == .resolving {
            try? await downloadRepo.updateState(downloadId: record.downloadId, state: .queued)
        }
    }

    func reconnectBackgroundSession() async {
        urlSession?.getTasksWithCompletionHandler { [self] _, _, downloadTasks in
            Task {
                await self.setActiveTaskCount(downloadTasks.count)
            }
        }
    }

    func updateStreamingState(isStreaming: Bool) async {
        self.isStreaming = isStreaming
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
        try? await downloadRepo.updateState(downloadId: record.downloadId, state: .resolving)
        // Resolution and actual download start will be implemented when StreamRepository is wired
        // For now, the state machine and queue management are in place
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
