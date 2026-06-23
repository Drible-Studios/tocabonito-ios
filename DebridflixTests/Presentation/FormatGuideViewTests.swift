// DebridflixTests/Presentation/FormatGuideViewTests.swift
import Testing
@testable import Debridflix

@Suite("FormatGuideView")
struct FormatGuideViewTests {

    @Test func sourceSectionContainsAllItems() {
        let items = FormatGuideView.sourceItems
        let names = items.map(\.name)
        #expect(names == ["BluRay", "WEB-DL", "WEBRip", "TS", "CAM"])
    }

    @Test func codecSectionContainsAllItems() {
        let items = FormatGuideView.codecItems
        let names = items.map(\.name)
        #expect(names == ["H264", "H265", "AV1"])
    }

    @Test func hdrSectionContainsAllItems() {
        let items = FormatGuideView.hdrItems
        let names = items.map(\.name)
        #expect(names == ["Dolby Vision", "HDR10+", "HDR10", "HDR"])
    }

    @Test func eachItemHasSummaryAndDetail() {
        let allItems = FormatGuideView.sourceItems + FormatGuideView.codecItems + FormatGuideView.hdrItems
        for item in allItems {
            #expect(!item.summary.isEmpty)
            #expect(!item.detail.isEmpty)
            #expect(item.summary != item.detail)
        }
    }
}
