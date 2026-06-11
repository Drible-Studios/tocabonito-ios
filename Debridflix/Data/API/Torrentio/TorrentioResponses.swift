import Foundation

struct TorrentioResponse: Decodable, Sendable {
    let streams: [TorrentioStream]?
}

struct TorrentioStream: Decodable, Sendable {
    let name: String?
    let title: String?
    let infoHash: String?
    let fileIdx: Int?

    var parsedQuality: String {
        let text = (title ?? name ?? "").lowercased()
        if text.contains("2160p") || text.contains("4k") { return "4K" }
        if text.contains("1080p") { return "1080p" }
        if text.contains("720p") { return "720p" }
        if text.contains("480p") { return "480p" }
        return "Unknown"
    }

    var parsedSize: String {
        guard let title else { return "N/A" }
        let pattern = #"(\d+\.?\d*)\s*(GB|MB|TB)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: title, range: NSRange(title.startIndex..., in: title)) else {
            return "N/A"
        }
        let range = Range(match.range, in: title)!
        return String(title[range])
    }

    var parsedTitle: String {
        let components = (title ?? name ?? "").components(separatedBy: "\n")
        return components.first ?? "Unknown"
    }

    func toStreamOption() -> StreamOption? {
        guard let infoHash, !infoHash.isEmpty else { return nil }
        return StreamOption(
            title: parsedTitle,
            quality: parsedQuality,
            size: parsedSize,
            infoHash: infoHash,
            fileIndex: fileIdx ?? 0
        )
    }
}
