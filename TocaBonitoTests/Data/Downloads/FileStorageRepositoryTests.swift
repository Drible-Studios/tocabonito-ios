// TocaBonitoTests/Data/Downloads/FileStorageRepositoryTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("LocalFileStorageRepository")
struct FileStorageRepositoryTests {

    private func makeTempRepo() -> LocalFileStorageRepository {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        return LocalFileStorageRepository(baseDirectory: tempDir)
    }

    @Test func allocateCreatesDirectory() {
        let repo = makeTempRepo()
        let url = repo.allocate(downloadId: "d1", mediaId: "tt1234", episodeId: nil, ext: "mkv")
        #expect(url.pathExtension == "mkv")
        #expect(url.path.contains("tt1234"))
        #expect(url.path.contains("movie"))
    }

    @Test func allocateWithEpisode() {
        let repo = makeTempRepo()
        let url = repo.allocate(downloadId: "d1", mediaId: "tt1234", episodeId: "s1e3", ext: "mp4")
        #expect(url.path.contains("s1e3"))
    }

    @Test func moveToFinal() throws {
        let repo = makeTempRepo()
        let finalURL = repo.allocate(downloadId: "d1", mediaId: "tt1234", episodeId: nil, ext: "mkv")

        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("temp_video.mkv")
        FileManager.default.createFile(atPath: tempFile.path, contents: Data("test content".utf8))

        try repo.moveToFinal(from: tempFile, to: finalURL)
        #expect(FileManager.default.fileExists(atPath: finalURL.path))
        #expect(!FileManager.default.fileExists(atPath: tempFile.path))
    }

    @Test func deleteRemovesFile() throws {
        let repo = makeTempRepo()
        let url = repo.allocate(downloadId: "d1", mediaId: "tt1234", episodeId: nil, ext: "mkv")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: url.path, contents: Data(repeating: 0, count: 1024))

        try repo.delete(at: url)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func fileExistsWorks() {
        let repo = makeTempRepo()
        let url = repo.allocate(downloadId: "d1", mediaId: "tt1234", episodeId: nil, ext: "mkv")
        #expect(!repo.fileExists(at: url))

        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: url.path, contents: Data("x".utf8))
        #expect(repo.fileExists(at: url))
    }

    @Test func deviceFreeSpaceIsPositive() {
        let repo = makeTempRepo()
        let free = repo.deviceFreeSpace()
        #expect(free > 0)
    }
}
