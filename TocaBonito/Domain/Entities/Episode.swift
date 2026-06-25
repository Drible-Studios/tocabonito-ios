import Foundation

struct Episode: Sendable, Identifiable, Hashable {
    let id: String
    let name: String
    let overview: String
    let seasonNumber: Int
    let episodeNumber: Int
    let stillPath: String?
    let airDate: String?

    var stillURL: URL? {
        guard let stillPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w300\(stillPath)")
    }

    var formattedCode: String {
        "S\(String(format: "%02d", seasonNumber))E\(String(format: "%02d", episodeNumber))"
    }
}
