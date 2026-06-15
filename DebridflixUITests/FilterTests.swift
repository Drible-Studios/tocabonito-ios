import XCTest

final class FilterTests: DebridflixUITestBase {

    func testQualityFilterChipsAppear() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let allFilter = app.buttons["detail.filter.all"]
        XCTAssertTrue(waitForElement(allFilter, timeout: 15), "All filter chip should appear")

        let filter1080p = app.buttons["detail.filter.1080p"]
        XCTAssertTrue(filter1080p.exists, "1080p filter should exist")
    }

    func testSelectingFilterReducesStreamCount() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let allFilter = app.buttons["detail.filter.all"]
        XCTAssertTrue(waitForElement(allFilter, timeout: 15))
        sleep(2)

        let allCount = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")).count

        let filter1080p = app.buttons["detail.filter.1080p"]
        guard filter1080p.exists else {
            throw XCTSkip("No 1080p filter available")
        }
        filter1080p.tap()
        sleep(1)

        let filteredCount = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")).count
        XCTAssertLessThanOrEqual(filteredCount, allCount, "Filtering should reduce or maintain stream count")
    }

    func testFilterAllRestoresAllStreams() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let allFilter = app.buttons["detail.filter.all"]
        XCTAssertTrue(waitForElement(allFilter, timeout: 15))
        sleep(2)

        let initialCount = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")).count

        let filter1080p = app.buttons["detail.filter.1080p"]
        if filter1080p.exists {
            filter1080p.tap()
            sleep(1)
            allFilter.tap()
            sleep(1)

            let restoredCount = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'detail.stream.'")).count
            XCTAssertEqual(restoredCount, initialCount, "All filter should restore full stream list")
        }
    }
}
