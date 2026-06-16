import Foundation

struct SubtitleTrack: Sendable, Identifiable, Equatable, Hashable {
    let index: Int
    let name: String
    let languageCode: String?

    var id: Int { index }

    var displayName: String { name }

    static let disabled = SubtitleTrack(index: -1, name: "Off", languageCode: nil)

    static func == (lhs: SubtitleTrack, rhs: SubtitleTrack) -> Bool {
        lhs.index == rhs.index
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(index)
    }
}
