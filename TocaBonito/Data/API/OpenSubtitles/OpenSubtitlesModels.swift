import Foundation

struct OSSearchResponse: Decodable, Sendable {
    let totalPages: Int
    let totalCount: Int
    let page: Int
    let data: [OSSubtitleResult]
}

struct OSSubtitleResult: Decodable, Sendable {
    let id: String
    let attributes: OSSubtitleAttributes
}

struct OSSubtitleAttributes: Decodable, Sendable {
    let subtitleId: String
    let language: String
    let downloadCount: Int
    let hearingImpaired: Bool
    let release: String?
    let files: [OSSubtitleFile]
}

struct OSSubtitleFile: Decodable, Sendable {
    let fileId: Int
    let fileName: String
}

struct OSLoginResponse: Decodable, Sendable {
    let token: String
}

struct OSDownloadResponse: Decodable, Sendable {
    let link: String
    let remaining: Int
}
