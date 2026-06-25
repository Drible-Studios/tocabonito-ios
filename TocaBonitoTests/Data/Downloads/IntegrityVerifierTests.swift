// TocaBonitoTests/Data/Downloads/IntegrityVerifierTests.swift
import Testing
import Foundation
@testable import TocaBonito

@Suite("IntegrityVerifier")
struct IntegrityVerifierTests {

    private func createTempFile(size: Int, content: Data? = nil) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".tmp")
        let data = content ?? Data(repeating: 0x42, count: size)
        FileManager.default.createFile(atPath: url.path, contents: data)
        return url
    }

    @Test func sizeMismatchDetected() async {
        let verifier = AVAssetIntegrityVerifier()
        let file = createTempFile(size: 1000)
        let result = await verifier.verify(fileURL: file, expectedSize: 2000, fileExtension: "mkv")
        if case .corrupted(let reason) = result {
            #expect(reason.contains("Size mismatch"))
        } else {
            #expect(Bool(false), "Expected corrupted result")
        }
        try? FileManager.default.removeItem(at: file)
    }

    @Test func emptyFileDetected() async {
        let verifier = AVAssetIntegrityVerifier()
        let file = createTempFile(size: 0)
        let result = await verifier.verify(fileURL: file, expectedSize: 0, fileExtension: "mp4")
        if case .corrupted(let reason) = result {
            #expect(reason.contains("empty"))
        } else {
            #expect(Bool(false), "Expected corrupted result")
        }
        try? FileManager.default.removeItem(at: file)
    }

    @Test func sizeMatchWithNonNativeFormatPasses() async {
        let verifier = AVAssetIntegrityVerifier()
        // MKV magic bytes: 0x1A 0x45 0xDF 0xA3
        var data = Data([0x1A, 0x45, 0xDF, 0xA3])
        data.append(Data(repeating: 0, count: 9996))
        let file = createTempFile(size: 0, content: data)
        let result = await verifier.verify(fileURL: file, expectedSize: 10000, fileExtension: "mkv")
        #expect(result == .valid)
        try? FileManager.default.removeItem(at: file)
    }

    @Test func invalidMagicBytesDetected() async {
        let verifier = AVAssetIntegrityVerifier()
        let data = Data(repeating: 0xFF, count: 10000)
        let file = createTempFile(size: 0, content: data)
        let result = await verifier.verify(fileURL: file, expectedSize: 10000, fileExtension: "mkv")
        if case .corrupted(let reason) = result {
            #expect(reason.contains("magic bytes"))
        } else {
            #expect(Bool(false), "Expected corrupted result")
        }
        try? FileManager.default.removeItem(at: file)
    }
}
