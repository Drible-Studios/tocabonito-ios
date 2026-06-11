import Foundation

struct StreamLink: Sendable {
    let id: String
    let fileName: String
    let fileSize: Int
    let hlsURL: URL?
    let directURL: URL
    let quality: StreamQuality

    enum StreamQuality: String, Sendable, CaseIterable {
        case full
        case high = "h264WebDL"
        case medium = "h264Mobile"
        case low = "divx"
    }
}
