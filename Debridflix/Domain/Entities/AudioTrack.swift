import Foundation

struct AudioTrack: Sendable, Identifiable, Equatable, Hashable {
    let index: Int
    let name: String
    let languageCode: String?

    var id: Int { index }

    var displayName: String { name }

    static let disabled = AudioTrack(index: -1, name: "Off", languageCode: nil)

    static func == (lhs: AudioTrack, rhs: AudioTrack) -> Bool {
        lhs.index == rhs.index
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(index)
    }
}
