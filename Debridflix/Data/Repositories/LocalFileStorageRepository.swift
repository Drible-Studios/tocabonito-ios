// Debridflix/Data/Repositories/LocalFileStorageRepository.swift
import Foundation

final class LocalFileStorageRepository: FileStorageRepository, @unchecked Sendable {
    private let baseDirectory: URL
    private let fileManager = FileManager.default

    init(baseDirectory: URL? = nil) {
        if let baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.baseDirectory = appSupport.appendingPathComponent("Downloads", isDirectory: true)
        }
    }

    func allocate(downloadId: String, mediaId: String, episodeId: String?, ext: String) -> URL {
        let subdir = episodeId ?? "movie"
        let dir = baseDirectory.appendingPathComponent(mediaId, isDirectory: true)
            .appendingPathComponent(subdir, isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("video.\(ext)")
    }

    func moveToFinal(from tempURL: URL, to finalURL: URL) throws {
        let dir = finalURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: finalURL.path) {
            try fileManager.removeItem(at: finalURL)
        }
        try fileManager.moveItem(at: tempURL, to: finalURL)
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        var mutableURL = finalURL
        try mutableURL.setResourceValues(resourceValues)
    }

    func delete(at fileURL: URL) throws {
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
        let dir = fileURL.deletingLastPathComponent()
        let contents = try? fileManager.contentsOfDirectory(atPath: dir.path)
        if contents?.isEmpty == true {
            try? fileManager.removeItem(at: dir)
        }
    }

    func fileExists(at fileURL: URL) -> Bool {
        fileManager.fileExists(atPath: fileURL.path)
    }

    func totalUsedBytes() -> Int64 {
        guard fileManager.fileExists(atPath: baseDirectory.path) else { return 0 }
        let enumerator = fileManager.enumerator(at: baseDirectory, includingPropertiesForKeys: [.fileSizeKey])
        var total: Int64 = 0
        while let url = enumerator?.nextObject() as? URL {
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            total += Int64(size)
        }
        return total
    }

    func deviceFreeSpace() -> Int64 {
        let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage ?? 0
    }
}
