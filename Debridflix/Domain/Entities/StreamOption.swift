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

    init(title: String, quality: String, size: String, seeders: Int = 0, metadata: StreamMetadata = StreamMetadata(codec: nil, hdr: nil, source: nil, languages: [], subtitles: []), infoHash: String, fileIndex: Int) {
        self.id = "\(infoHash):\(fileIndex)"
        self.title = title
        self.quality = quality
        self.size = size
        self.seeders = seeders
        self.metadata = metadata
        self.infoHash = infoHash
        self.fileIndex = fileIndex
    }

    var magnetLink: String {
        "magnet:?xt=urn:btih:\(infoHash)"
    }
}
