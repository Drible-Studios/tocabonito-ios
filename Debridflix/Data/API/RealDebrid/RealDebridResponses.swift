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

struct RDTranscodeResponse: Decodable, Sendable {
    struct TranscodeQuality: Decodable, Sendable {
        let full: TranscodeLink?
        let h264WebDl: TranscodeLink?
        let h264Mobile: TranscodeLink?
        let divx: TranscodeLink?

        enum CodingKeys: String, CodingKey {
            case full
            case h264WebDl = "h264WebDL"
            case h264Mobile
            case divx
        }
    }

    struct TranscodeLink: Decodable, Sendable {
        let url: String?
    }

    // Flat structure: keys are "apple", "dash", quality names, etc.
    // We only care about HLS (apple)
    let apple: TranscodeLink?

    var hlsURL: URL? {
        guard let urlString = apple?.url else { return nil }
        return URL(string: urlString)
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
