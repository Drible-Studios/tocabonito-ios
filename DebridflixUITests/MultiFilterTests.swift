import XCTest

final class MultiFilterTests: DebridflixUITestBase {

    func testSourceFilterChipsAppear() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let sourceLabel = app.staticTexts["Source"]
        if !sourceLabel.waitForExistence(timeout: 10) {
            throw XCTSkip("No source filter available for this title")
        }
        XCTAssertTrue(sourceLabel.exists, "Source filter row should appear")
    }

    func testCodecFilterChipsAppear() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let codecLabel = app.staticTexts["Codec"]
        if !codecLabel.waitForExistence(timeout: 10) {
            throw XCTSkip("No codec filter available for this title")
        }
        XCTAssertTrue(codecLabel.exists, "Codec filter row should appear")
    }

    func testAudioFilterChipsAppear() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let audioLabel = app.staticTexts["Audio"]
        if !audioLabel.waitForExistence(timeout: 10) {
            throw XCTSkip("No audio filter available for this title")
        }
        XCTAssertTrue(audioLabel.exists, "Audio filter row should appear")
    }

    func testSourceFilterReducesStreams() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let allCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        guard allCount > 0 else {
            throw XCTSkip("No streams available")
        }

        let webDLButton = app.buttons.matching(
            NSPredicate(format: "label == 'WEB-DL'")
        ).firstMatch
        guard webDLButton.waitForExistence(timeout: 5) else {
            throw XCTSkip("No WEB-DL filter available")
        }
        webDLButton.tap()
        sleep(1)

        let filteredCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        XCTAssertLessThanOrEqual(filteredCount, allCount, "Source filter should reduce stream count")
    }

    func testCodecFilterReducesStreams() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let allCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        guard allCount > 0 else {
            throw XCTSkip("No streams available")
        }

        let h264Button = app.buttons.matching(
            NSPredicate(format: "label == 'H264'")
        ).firstMatch
        guard h264Button.waitForExistence(timeout: 5) else {
            throw XCTSkip("No H264 filter available")
        }
        h264Button.tap()
        sleep(1)

        let filteredCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        XCTAssertLessThanOrEqual(filteredCount, allCount, "Codec filter should reduce stream count")
    }

    func testCombinedFilters() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let allCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        guard allCount > 2 else {
            throw XCTSkip("Not enough streams to test combined filters")
        }

        // Apply quality filter
        let filter1080p = app.buttons["detail.filter.1080p"]
        if filter1080p.exists {
            filter1080p.tap()
            sleep(1)
        }

        let afterQuality = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count

        // Apply source filter
        let webDLButton = app.buttons.matching(
            NSPredicate(format: "label == 'WEB-DL'")
        ).firstMatch
        if webDLButton.exists {
            webDLButton.tap()
            sleep(1)
        }

        let afterBoth = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        XCTAssertLessThanOrEqual(afterBoth, afterQuality, "Combined filters should further reduce count")
    }

    func testAllButtonClearsAllFilters() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let allFilter = app.buttons["detail.filter.all"]
        XCTAssertTrue(waitForElement(allFilter, timeout: 15))
        sleep(2)

        let initialCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count

        // Apply some filter
        let filter1080p = app.buttons["detail.filter.1080p"]
        if filter1080p.exists {
            filter1080p.tap()
            sleep(1)
        }

        // Clear with All
        allFilter.tap()
        sleep(1)

        let restoredCount = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")
        ).count
        XCTAssertEqual(restoredCount, initialCount, "All button should restore full stream list")
    }

    func test4KFilterAppearsFirst() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")
        sleep(5)

        let filter4K = app.buttons["detail.filter.4K"]
        let filter1080p = app.buttons["detail.filter.1080p"]

        guard filter4K.waitForExistence(timeout: 10) else {
            throw XCTSkip("No 4K streams available")
        }
        guard filter1080p.exists else {
            throw XCTSkip("No 1080p streams available")
        }

        // 4K button should appear before 1080p (left of it)
        XCTAssertLessThan(filter4K.frame.minX, filter1080p.frame.minX, "4K filter should appear before 1080p")
    }
}
