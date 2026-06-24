// Debridflix/Data/Downloads/IntegrityVerifier.swift
import Foundation
import AVFoundation

enum IntegrityResult: Sendable, Equatable {
    case valid
    case corrupted(reason: String)
}

protocol IntegrityVerifier: Sendable {
    func verify(fileURL: URL, expectedSize: Int64, fileExtension: String) async -> IntegrityResult
}

struct AVAssetIntegrityVerifier: IntegrityVerifier {
    private static let nativeFormats: Set<String> = ["mp4", "mov", "m4v", "m3u8"]

    private static let magicBytes: [String: [UInt8]] = [
        "mkv": [0x1A, 0x45, 0xDF, 0xA3],
        "webm": [0x1A, 0x45, 0xDF, 0xA3],
        "avi": [0x52, 0x49, 0x46, 0x46],  // RIFF
    ]

    func verify(fileURL: URL, expectedSize: Int64, fileExtension: String) async -> IntegrityResult {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let fileSize = attrs[.size] as? Int64 else {
            return .corrupted(reason: "Cannot read file attributes")
        }

        if fileSize == 0 {
            return .corrupted(reason: "File is empty")
        }

        if expectedSize > 0 && fileSize != expectedSize {
            return .corrupted(reason: "Size mismatch: expected \(expectedSize), got \(fileSize)")
        }

        let ext = fileExtension.lowercased()
        if Self.nativeFormats.contains(ext) {
            return await verifyNativeFormat(fileURL: fileURL)
        } else {
            return verifyNonNativeFormat(fileURL: fileURL, ext: ext)
        }
    }

    private func verifyNativeFormat(fileURL: URL) async -> IntegrityResult {
        let asset = AVURLAsset(url: fileURL)
        do {
            let isPlayable = try await asset.load(.isPlayable)
            guard isPlayable else {
                return .corrupted(reason: "AVAsset reports file is not playable")
            }
            let duration = try await asset.load(.duration)
            guard duration.seconds > 0 else {
                return .corrupted(reason: "File has zero duration")
            }
            return .valid
        } catch {
            return .corrupted(reason: "AVAsset load failed: \(error.localizedDescription)")
        }
    }

    private func verifyNonNativeFormat(fileURL: URL, ext: String) -> IntegrityResult {
        guard let expectedMagic = Self.magicBytes[ext] else {
            return .valid // unknown format, skip magic check
        }

        guard let handle = try? FileHandle(forReadingFrom: fileURL) else {
            return .corrupted(reason: "Cannot open file for reading")
        }
        defer { try? handle.close() }

        let headerData = handle.readData(ofLength: expectedMagic.count)
        guard headerData.count == expectedMagic.count else {
            return .corrupted(reason: "File too short for magic bytes check")
        }

        let headerBytes = [UInt8](headerData)
        guard headerBytes == expectedMagic else {
            return .corrupted(reason: "Invalid magic bytes for \(ext) format")
        }

        return .valid
    }
}
