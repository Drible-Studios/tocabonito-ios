import Foundation

struct StreamOption: Sendable, Identifiable, Hashable {
    let id: String
    let title: String
    let quality: String
    let size: String
    let seeders: Int
    let metadata: StreamMetadata
    let infoHash: String
    let fileIndex: Int
    let resolverURL: URL?

    init(title: String, quality: String, size: String, seeders: Int = 0, metadata: StreamMetadata = StreamMetadata(codec: nil, hdr: nil, source: nil, languages: [], subtitles: []), infoHash: String, fileIndex: Int, resolverURL: URL? = nil) {
        self.id = "\(infoHash):\(fileIndex):\(resolverURL?.absoluteString ?? title)"
        self.title = title
        self.quality = quality
        self.size = size
        self.seeders = seeders
        self.metadata = metadata
        self.infoHash = infoHash
        self.fileIndex = fileIndex
        self.resolverURL = resolverURL
    }

    var magnetLink: String {
        "magnet:?xt=urn:btih:\(infoHash)"
    }

    /// Returns a playability tier for sorting (lower = preferred).
    /// Tier 1: H264 (natively decoded on iOS without transcoding)
    /// Tier 2: matches the given file extension (e.g. "mkv") in the title
    /// Tier 3: everything else (HEVC, unknown)
    func playabilityTier(fileExtension: String) -> Int {
        if metadata.codec == "H264" { return 1 }
        let lower = title.lowercased()
        if lower.contains(".\(fileExtension.lowercased())") { return 2 }
        return 3
    }
}
