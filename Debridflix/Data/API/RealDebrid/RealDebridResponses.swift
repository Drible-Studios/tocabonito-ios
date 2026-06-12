import Foundation

struct RDAddMagnetResponse: Decodable, Sendable {
    let id: String
    let uri: String
}

struct RDTorrentInfo: Decodable, Sendable {
    let id: String
    let filename: String
    let status: String
    let links: [String]
    let progress: Double?
    let files: [RDFile]?

    struct RDFile: Decodable, Sendable {
        let id: Int
        let path: String
        let bytes: Int
        let selected: Int
    }

    var isCached: Bool {
        status == "downloaded"
    }
}

struct RDUnrestrictResponse: Decodable, Sendable {
    let id: String
    let filename: String
    let filesize: Int
    let download: String

    var downloadURL: URL? {
        URL(string: download)
    }
}

struct RDTranscodeResponse: Sendable {
    let hlsURL: URL?
    let rawJSON: String

    init(hlsURL: URL?, rawJSON: String = "") {
        self.hlsURL = hlsURL
        self.rawJSON = rawJSON
    }
}

struct RDUserResponse: Decodable, Sendable {
    let id: Int
    let username: String
    let email: String
    let type: String
    let premium: Int
    let expiration: String
}
