import Foundation

struct StreamMetadata: Sendable, Hashable {
    let codec: String?
    let hdr: String?
    let source: String?
    let languages: [String]
    let subtitles: [String]

    var videoTypeLabel: String {
        [source, codec, hdr].compactMap { $0 }.joined(separator: " ")
    }

    var languageLabel: String {
        languages.isEmpty ? "" : languages.joined(separator: "/")
    }

    var subtitleLabel: String {
        subtitles.isEmpty ? "" : subtitles.joined(separator: "/")
    }
}

enum StreamMetadataParser {
    static func parse(title: String) -> StreamMetadata {
        StreamMetadata(
            codec: parseCodec(title),
            hdr: parseHDR(title),
            source: parseSource(title),
            languages: parseLanguages(title),
            subtitles: parseSubtitles(title)
        )
    }

    private static func parseCodec(_ text: String) -> String? {
        let lower = text.lowercased()
        if lower.contains("hevc") || lower.contains("x265") || lower.contains("h265") || lower.contains("h.265") {
            return "H265"
        }
        if lower.contains("x264") || lower.contains("h264") || lower.contains("h.264") {
            return "H264"
        }
        if lower.contains("av1") { return "AV1" }
        return nil
    }

    private static func parseHDR(_ text: String) -> String? {
        let lower = text.lowercased()
        if lower.contains("dolby vision") || lower.contains(" dv") || lower.contains("|dv") || lower.contains(".dv.") {
            return "DV"
        }
        if lower.contains("hdr10+") { return "HDR10+" }
        if lower.contains("hdr10") { return "HDR10" }
        if lower.contains("hdr") { return "HDR" }
        return nil
    }

    private static func parseSource(_ text: String) -> String? {
        let lower = text.lowercased()
        if lower.contains("web-dl") || lower.contains("webdl") { return "WEB-DL" }
        if lower.contains("webrip") { return "WEBRip" }
        if lower.contains("bluray") || lower.contains("blu-ray") || lower.contains("remux") { return "BluRay" }
        if lower.contains("hdts") || lower.contains("telesync") || lower.contains("telecine") { return "TS" }
        if lower.contains("cam") || lower.contains("camrip") { return "CAM" }
        if lower.contains("dcprip") { return "WEBRip" }
        return nil
    }

    private static let flagToLanguage: [String: String] = [
        "🇬🇧": "EN", "🇺🇸": "EN",
        "🇮🇹": "IT", "🇫🇷": "FR", "🇩🇪": "DE", "🇪🇸": "ES",
        "🇧🇷": "PT", "🇵🇹": "PT",
        "🇷🇺": "RU", "🇯🇵": "JA", "🇰🇷": "KO", "🇨🇳": "ZH",
        "🇮🇳": "HI", "🇳🇱": "NL", "🇵🇱": "PL", "🇹🇷": "TR",
        "🇸🇪": "SV", "🇳🇴": "NO", "🇩🇰": "DA", "🇫🇮": "FI",
        "🇬🇷": "EL", "🇷🇴": "RO", "🇭🇺": "HU", "🇨🇿": "CS",
    ]

    private static let textToLanguage: [(pattern: String, code: String)] = [
        ("eng", "EN"), ("ita", "IT"), ("fre", "FR"), ("fra", "FR"),
        ("ger", "DE"), ("deu", "DE"), ("spa", "ES"), ("por", "PT"),
        ("rus", "RU"), ("jpn", "JA"), ("kor", "KO"), ("chi", "ZH"),
        ("dut", "NL"), ("pol", "PL"), ("tur", "TR"), ("hin", "HI"),
    ]

    private static func parseLanguages(_ text: String) -> [String] {
        var langs: [String] = []

        for (flag, code) in flagToLanguage {
            if text.contains(flag) && !langs.contains(code) {
                langs.append(code)
            }
        }

        let lower = text.lowercased()

        if lower.contains("dual") && !langs.contains("DUAL") {
            langs.append("DUAL")
        }

        if lower.contains("multi") && !langs.contains("MULTI") {
            langs.append("MULTI")
        }

        let subIndex = lower.range(of: "sub")?.lowerBound ?? lower.endIndex
        let audioSection = String(lower[lower.startIndex..<subIndex])

        for (pattern, code) in textToLanguage {
            if audioSection.contains(pattern) && !langs.contains(code) {
                langs.append(code)
            }
        }

        if !langs.contains("PT") {
            if audioSection.contains("dublado") || audioSection.contains("nacional") ||
               audioSection.contains("pt-br") || audioSection.contains("pt_br") ||
               audioSection.contains("ptbr") {
                langs.append("PT")
            }
        }

        return langs
    }

    private static func parseSubtitles(_ text: String) -> [String] {
        let lower = text.lowercased()
        guard let subRange = lower.range(of: "sub") else { return [] }
        let subSection = String(lower[subRange.lowerBound...])

        var subs: [String] = []
        for (pattern, code) in textToLanguage {
            if subSection.contains(pattern) && !subs.contains(code) {
                subs.append(code)
            }
        }
        return subs
    }
}
