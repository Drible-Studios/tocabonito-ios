import Foundation
import os

private let logger = Logger(subsystem: "com.debridflix", category: "TorrentioParser")

struct TorrentioResponse: Decodable, Sendable {
    let streams: [TorrentioStream]?
}

struct TorrentioStream: Decodable, Sendable {
    let name: String?
    let title: String?
    let infoHash: String?
    let fileIdx: Int?
    let url: String?
    let behaviorHints: BehaviorHints?

    struct BehaviorHints: Decodable, Sendable {
        let bingeGroup: String?
        let filename: String?
    }

    var resolvedInfoHash: String? {
        if let infoHash, !infoHash.isEmpty {
            return infoHash
        }
        if let url {
            return Self.extractInfoHash(from: url)
        }
        if let bingeGroup = behaviorHints?.bingeGroup {
            return Self.extractInfoHash(from: bingeGroup)
        }
        return nil
    }

    var resolvedFileIndex: Int {
        if let fileIdx { return fileIdx }
        if let url {
            return Self.extractFileIndex(from: url)
        }
        return 0
    }

    private static func extractInfoHash(from text: String) -> String? {
        let pattern = #"([a-fA-F0-9]{40})"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[range])
    }

    private static func extractFileIndex(from url: String) -> Int {
        let components = url.components(separatedBy: "/")
        if let hashIdx = components.firstIndex(where: { $0.count == 40 && $0.range(of: #"^[a-fA-F0-9]+$"#, options: .regularExpression) != nil }),
           hashIdx + 1 < components.count,
           let idx = Int(components[hashIdx + 1]) {
            return idx
        }
        return 0
    }

    var parsedQuality: String {
        let text = (title ?? name ?? "").lowercased()
        if text.contains("2160p") || text.contains("4k") { return "4K" }
        if text.contains("1080p") { return "1080p" }
        if text.contains("720p") { return "720p" }
        if text.contains("480p") { return "480p" }
        return "Unknown"
    }

    var parsedSeeders: Int {
        guard let title else { return 0 }
        let pattern = #"👤\s*(\d+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: title, range: NSRange(title.startIndex..., in: title)),
              let range = Range(match.range(at: 1), in: title) else {
            return 0
        }
        return Int(title[range]) ?? 0
    }

    var is4K: Bool {
        parsedQuality == "4K"
    }

    var isH264: Bool {
        let text = (title ?? name ?? behaviorHints?.filename ?? "").lowercased()
        return text.contains("x264") || text.contains("h.264") || text.contains("h264")
    }

    var qualityGroup: Int {
        switch parsedQuality {
        case "4K": return 0
        case "1080p": return 1
        case "720p": return 2
        case "480p": return 3
        default: return 4
        }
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
        guard let hash = resolvedInfoHash else {
            logger.warning("⚠️ Stream skipped (no hash): name=\(self.name ?? "nil") url=\(self.url ?? "nil")")
            return nil
        }
        let fullText = [title, name].compactMap { $0 }.joined(separator: "\n")
        let metadata = StreamMetadataParser.parse(title: fullText)
        let resolverURL: URL? = if let url { URL(string: url) } else { nil }
        return StreamOption(
            title: parsedTitle,
            quality: parsedQuality,
            size: parsedSize,
            seeders: parsedSeeders,
            metadata: metadata,
            infoHash: hash,
            fileIndex: resolvedFileIndex,
            resolverURL: resolverURL
        )
    }
}
