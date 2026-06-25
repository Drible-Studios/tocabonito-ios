// Debridflix/Mocks/MockDataPortabilityService.swift
import Foundation

actor MockDataPortabilityService: DataPortabilityService {
    var exportResult: PortableBackup?
    var importError: Error?
    var lastImportedBackup: PortableBackup?
    var importCallCount = 0

    func exportAll() async throws -> PortableBackup {
        guard let result = exportResult else {
            return PortableBackup(
                version: 1,
                exportedAt: .now,
                sourceProvider: "mock",
                favorites: [],
                watchProgress: [],
                settings: [:]
            )
        }
        return result
    }

    func importAll(_ backup: PortableBackup) async throws -> ImportResult {
        importCallCount += 1
        lastImportedBackup = backup
        if let error = importError { throw error }
        return ImportResult(
            favoritesImported: backup.favorites.count,
            progressRecordsImported: backup.watchProgress.count,
            settingsImported: backup.settings.count,
            skippedDuplicates: 0
        )
    }
}
