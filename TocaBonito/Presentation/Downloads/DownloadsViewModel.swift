import Foundation
import os

private let logger = Logger(subsystem: "com.tocabonito", category: "DownloadsViewModel")

@Observable @MainActor
final class DownloadsViewModel {
    private let downloadManager: DownloadManager

    var downloads: [DownloadItem] = []
    var isLoading = false
    var showCancelConfirmation = false
    var pendingCancelId: String?
    private var refreshTask: Task<Void, Never>?

    init(downloadManager: DownloadManager) {
        self.downloadManager = downloadManager
    }

    func startPolling() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stopPolling() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    func refresh() async {
        let all = await downloadManager.allDownloads()
        downloads = all.sorted { a, b in
            let order: [DownloadState] = [.downloading, .resolving, .queued, .paused, .verifying, .failed, .completed, .cancelled]
            let ai = order.firstIndex(of: a.state) ?? order.count
            let bi = order.firstIndex(of: b.state) ?? order.count
            if ai != bi { return ai < bi }
            return a.dateQueued > b.dateQueued
        }
    }

    func pause(downloadId: String) async {
        do {
            try await downloadManager.pause(downloadId: downloadId)
            await refresh()
        } catch {
            logger.error("Pause failed: \(error.localizedDescription)")
        }
    }

    func resume(downloadId: String) async {
        do {
            try await downloadManager.resume(downloadId: downloadId)
            await refresh()
        } catch {
            logger.error("Resume failed: \(error.localizedDescription)")
        }
    }

    func requestCancel(downloadId: String) {
        pendingCancelId = downloadId
        showCancelConfirmation = true
    }

    func confirmCancel() async {
        guard let id = pendingCancelId else { return }
        pendingCancelId = nil
        do {
            try await downloadManager.cancel(downloadId: id)
            await refresh()
        } catch {
            logger.error("Cancel failed: \(error.localizedDescription)")
        }
    }

    func retry(downloadId: String) async {
        do {
            try await downloadManager.retry(downloadId: downloadId)
            await refresh()
        } catch {
            logger.error("Retry failed: \(error.localizedDescription)")
        }
    }

    func remove(downloadId: String) async {
        do {
            try await downloadManager.remove(downloadId: downloadId)
            await refresh()
        } catch {
            logger.error("Remove failed: \(error.localizedDescription)")
        }
    }
}
