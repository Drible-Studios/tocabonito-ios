import Foundation

struct SubtitleTrack: Sendable, Identifiable, Equatable, Hashable {
    let index: Int
    let name: String
    let languageCode: String?
    let codec: String?
    var isExternal: Bool = false
    var externalURL: String? = nil

    init(index: Int, name: String, languageCode: String?, codec: String? = nil, isExternal: Bool = false, externalURL: String? = nil) {
        self.index = index
        self.name = name
        self.languageCode = languageCode
        self.codec = codec
        self.isExternal = isExternal
        self.externalURL = externalURL
    }

    var id: Int { index }

    var isBitmap: Bool {
        guard let codec = codec?.lowercased() else { return false }
        return codec.contains("pgs") || codec.contains("hdmv") || codec.contains("dvdsub") || codec.contains("dvb")
    }

    var displayName: String {
        if isBitmap {
            return "\(name) (Bitmap)"
        }
        return name
    }

    static let disabled = SubtitleTrack(index: -1, name: "Off", languageCode: nil)

    static func == (lhs: SubtitleTrack, rhs: SubtitleTrack) -> Bool {
        lhs.index == rhs.index
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(index)
    }
}
