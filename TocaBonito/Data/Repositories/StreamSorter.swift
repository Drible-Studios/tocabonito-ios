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

            let aSource = sourceOrder(a.metadata.source)
            let bSource = sourceOrder(b.metadata.source)
            if aSource != bSource { return aSource < bSource }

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

    private static func sourceOrder(_ source: String?) -> Int {
        switch source {
        case "BluRay": return 0
        case "WEB-DL": return 1
        case "WEBRip": return 2
        case "TS": return 4
        case "CAM": return 5
        default: return 3
        }
    }
}
