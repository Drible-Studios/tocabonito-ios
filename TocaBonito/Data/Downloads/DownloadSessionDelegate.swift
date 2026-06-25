import Foundation

final class DownloadSessionDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let fileStorage: any FileStorageRepository
    private let onProgress: @Sendable (String, Int64, Int64) -> Void
    private let onComplete: @Sendable (String, URL) -> Void
    private let onError: @Sendable (String, Error?, Int?) -> Void

    private let taskIdMap: NSMapTable<URLSessionTask, NSString> = .strongToStrongObjects()
    private let lock = NSLock()

    init(
        fileStorage: any FileStorageRepository,
        onProgress: @escaping @Sendable (String, Int64, Int64) -> Void,
        onComplete: @escaping @Sendable (String, URL) -> Void,
        onError: @escaping @Sendable (String, Error?, Int?) -> Void
    ) {
        self.fileStorage = fileStorage
        self.onProgress = onProgress
        self.onComplete = onComplete
        self.onError = onError
    }

    func registerTask(_ task: URLSessionDownloadTask, downloadId: String) {
        lock.withLock {
            taskIdMap.setObject(downloadId as NSString, forKey: task)
        }
    }

    private func downloadId(for task: URLSessionTask) -> String? {
        if let mapped = lock.withLock({ taskIdMap.object(forKey: task) as? String }) {
            return mapped
        }
        if let desc = task.taskDescription, !desc.isEmpty {
            lock.withLock { taskIdMap.setObject(desc as NSString, forKey: task) }
            return desc
        }
        return nil
    }

    // MARK: - URLSessionDownloadDelegate

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let id = downloadId(for: downloadTask) else { return }

        // CRITICAL: Must move file SYNCHRONOUSLY before this method returns.
        // iOS deletes the temp file immediately after this method returns.
        let ext = downloadTask.response?.suggestedFilename?.split(separator: ".").last.map(String.init) ?? "mkv"
        // downloadId format: mediaId_episodeOrMovie_infoHash
        let parts = id.split(separator: "_", maxSplits: 2).map(String.init)
        let mediaId = parts.count > 0 ? parts[0] : "unknown"
        let episodeId: String? = (parts.count > 1 && parts[1] != "movie") ? parts[1] : nil

        let finalURL = fileStorage.allocate(downloadId: id, mediaId: mediaId, episodeId: episodeId, ext: ext)
        do {
            try fileStorage.moveToFinal(from: location, to: finalURL)
            onComplete(id, finalURL)
        } catch {
            onError(id, error, nil)
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let id = downloadId(for: downloadTask) else { return }
        onProgress(id, totalBytesWritten, totalBytesExpectedToWrite)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let id = downloadId(for: task) else { return }
        guard let error else { return } // nil error means success (handled in didFinishDownloadingTo)

        let statusCode = (task.response as? HTTPURLResponse)?.statusCode
        onError(id, error, statusCode)
    }

    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: Error?) {
        // Session invalidated — will need to recreate
    }
}
