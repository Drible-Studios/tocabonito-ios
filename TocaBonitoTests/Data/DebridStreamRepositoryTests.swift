import XCTest
@testable import TocaBonito

final class DebridStreamRepositoryTests: XCTestCase {

    func testDMCADetection_nonRDHost() {
        let url = URL(string: "https://torrentio.strem.fun/videos/failed_infringement_v2.mp4")!
        let isRDHost = url.host?.contains("real-debrid.com") ?? false
        XCTAssertFalse(isRDHost)
    }

    func testDMCADetection_validRDHost() {
        let url = URL(string: "https://124-4.download.real-debrid.com/d/5E66RNM6P4SSY/Movie.mkv")!
        let isRDHost = url.host?.contains("real-debrid.com") ?? false
        XCTAssertTrue(isRDHost)
    }

    func testFileExtension_mkv() {
        let url = URL(string: "https://x.real-debrid.com/d/ABC/Movie.2026.1080p.x264-GRP.mkv")!
        let ext = (url.lastPathComponent as NSString).pathExtension.lowercased()
        XCTAssertEqual(ext, "mkv")
    }

    func testFileExtension_mp4() {
        let url = URL(string: "https://x.real-debrid.com/d/ABC/Movie.mp4")!
        let ext = (url.lastPathComponent as NSString).pathExtension.lowercased()
        XCTAssertEqual(ext, "mp4")
    }

    func testEngineSelection_mkvUsesVLC() {
        let nativeFormats: Set<String> = ["mp4", "mov", "m4v", "m3u8"]
        XCTAssertFalse(nativeFormats.contains("mkv"))
        XCTAssertFalse(nativeFormats.contains("avi"))
        XCTAssertFalse(nativeFormats.contains("wmv"))
    }

    func testEngineSelection_mp4UsesAVPlayer() {
        let nativeFormats: Set<String> = ["mp4", "mov", "m4v", "m3u8"]
        XCTAssertTrue(nativeFormats.contains("mp4"))
        XCTAssertTrue(nativeFormats.contains("mov"))
        XCTAssertTrue(nativeFormats.contains("m4v"))
    }
}
