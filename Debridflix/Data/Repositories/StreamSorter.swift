import Foundation

enum StreamSorter {
    static func sort(_ streams: [StreamOption]) -> [StreamOption] {
        streams.sorted { a, b in
            let aQuality = qualityOrder(a.quality)
            let bQuality = qualityOrder(b.quality)
            if aQuality != bQuality { return aQuality < bQuality }

            let aPt = hasPtAudio(a.metadata.languages)
            let bPt = hasPtAudio(b.metadata.languages)
            if aPt != bPt { return aPt }

            let aTier = a.playabilityTier(fileExtension: "mkv")
            let bTier = b.playabilityTier(fileExtension: "mkv")
            if aTier != bTier { return aTier < bTier }

            return a.seeders > b.seeders
        }
    }

    private static func hasPtAudio(_ languages: [String]) -> Bool {
        languages.contains("PT") || languages.contains("DUAL") || languages.contains("MULTI")
    }

    private static func qualityOrder(_ quality: String) -> Int {
        switch quality {
        case "4K": return 0
        case "1080p": return 1
        case "720p": return 2
        case "480p": return 3
        default: return 4
        }
    }
}
