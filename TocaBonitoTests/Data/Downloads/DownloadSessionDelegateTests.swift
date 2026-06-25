// TocaBonitoTests/Data/Downloads/DownloadSessionDelegateTests.swift
import Testing
import Foundation
@testable import TocaBonito

private actor CallTracker: Sendable {
    var progressIds: [String] = []
    var completeIds: [String] = []
    var errorIds: [String] = []

    func trackProgress(_ id: String) { progressIds.append(id) }
    func trackComplete(_ id: String) { completeIds.append(id) }
    func trackError(_ id: String) { errorIds.append(id) }
}

@Suite("DownloadSessionDelegate")
struct DownloadSessionDelegateTests {

    private func makeDelegate() -> (DownloadSessionDelegate, CallTracker) {
        let tracker = CallTracker()
        let fileStorage = MockFileStorageRepository()

        let delegate = DownloadSessionDelegate(
            fileStorage: fileStorage,
            onProgress: { id, _, _ in Task { await tracker.trackProgress(id) } },
            onComplete: { id, _ in Task { await tracker.trackComplete(id) } },
            onError: { id, _, _ in Task { await tracker.trackError(id) } }
        )
        return (delegate, tracker)
    }

    @Test func progressReportsCorrectIdForRegisteredTask() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)

        delegate.registerTask(task, downloadId: "registered_id")
        delegate.urlSession(session, downloadTask: task, didWriteData: 100, totalBytesWritten: 500, totalBytesExpectedToWrite: 1000)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.progressIds
        #expect(ids.contains("registered_id"))
    }

    @Test func progressUsesTaskDescriptionAsFallback() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)
        task.taskDescription = "fallback_download_id"

        // NOT registered — simulate app restart, delegate has empty taskIdMap
        delegate.urlSession(session, downloadTask: task, didWriteData: 100, totalBytesWritten: 500, totalBytesExpectedToWrite: 1000)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.progressIds
        #expect(ids.contains("fallback_download_id"))
    }

    @Test func taskWithNoDescriptionAndNotRegisteredIsIgnored() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)
        // taskDescription defaults to nil

        delegate.urlSession(session, downloadTask: task, didWriteData: 100, totalBytesWritten: 100, totalBytesExpectedToWrite: 1000)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.progressIds
        #expect(ids.isEmpty)
    }

    @Test func errorReportsCorrectIdForRegisteredTask() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)

        delegate.registerTask(task, downloadId: "error_test_id")

        let error = NSError(domain: NSURLErrorDomain, code: -1, userInfo: nil)
        delegate.urlSession(session, task: task, didCompleteWithError: error)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.errorIds
        #expect(ids.contains("error_test_id"))
    }

    @Test func completionWithNilErrorIsIgnored() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)

        delegate.registerTask(task, downloadId: "success_id")
        delegate.urlSession(session, task: task, didCompleteWithError: nil)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.errorIds
        #expect(ids.isEmpty)
    }

    // MARK: - Regression: Reconnection formats

    @Test func oldFormatTaskDescriptionAutoRegisters() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)
        task.taskDescription = "tt1757678|"

        delegate.urlSession(session, downloadTask: task, didWriteData: 100, totalBytesWritten: 500, totalBytesExpectedToWrite: 1000)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.progressIds
        #expect(ids.contains("tt1757678|"))
    }

    @Test func newFormatTaskDescriptionAutoRegisters() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)
        task.taskDescription = "tt1757678_movie_deadbeefhash123"

        delegate.urlSession(session, downloadTask: task, didWriteData: 200, totalBytesWritten: 1000, totalBytesExpectedToWrite: 5000)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.progressIds
        #expect(ids.contains("tt1757678_movie_deadbeefhash123"))
    }

    @Test func emptyTaskDescriptionIgnored() async {
        let (delegate, tracker) = makeDelegate()
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let task = session.downloadTask(with: URL(string: "https://example.com/file.mkv")!)
        task.taskDescription = ""

        delegate.urlSession(session, downloadTask: task, didWriteData: 100, totalBytesWritten: 100, totalBytesExpectedToWrite: 1000)

        try? await Task.sleep(for: .milliseconds(100))
        let ids = await tracker.progressIds
        #expect(ids.isEmpty)
    }
}
