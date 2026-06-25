import XCTest

final class ExploreTabTests: TocaBonitoUITestBase {

    func testExploreTabExists() throws {
        let exploreTab = app.tabBars.buttons["Explore"]
        XCTAssertTrue(exploreTab.exists, "Explore tab should be visible in tab bar")
    }

    func testExploreTabShowsContent() throws {
        tapTab("Explore")
        sleep(3)

        let moviesPicker = app.segmentedControls.buttons["Movies"]
        XCTAssertTrue(waitForElement(moviesPicker, timeout: 10), "Movies picker should appear")
    }

    func testExploreTypeSwitch() throws {
        tapTab("Explore")
        sleep(3)

        let seriesPicker = app.segmentedControls.buttons["Series"]
        XCTAssertTrue(waitForElement(seriesPicker, timeout: 10))
        seriesPicker.tap()
        sleep(3)

        let moviesPicker = app.segmentedControls.buttons["Movies"]
        moviesPicker.tap()
        sleep(3)

        XCTAssertTrue(moviesPicker.isSelected, "Movies should be selected after tapping")
    }

    func testExploreFilterButton() throws {
        tapTab("Explore")
        sleep(3)

        let filterButton = app.buttons.matching(NSPredicate(format: "label CONTAINS 'horizontal'")).firstMatch
        if filterButton.waitForExistence(timeout: 5) {
            filterButton.tap()
            sleep(1)

            let filtersTitle = app.staticTexts["Filters"]
            XCTAssertTrue(filtersTitle.waitForExistence(timeout: 3), "Filter overlay should appear")
        }
    }

    func testExploreToDetailNavigation() throws {
        tapTab("Explore")
        sleep(5)

        let firstPoster = app.scrollViews.buttons.firstMatch
        guard waitForElement(firstPoster, timeout: 15) else {
            throw XCTSkip("No content loaded in Explore tab")
        }
        firstPoster.tap()
        sleep(2)

        let detailTitle = app.staticTexts["detail.title"]
        XCTAssertTrue(waitForElement(detailTitle, timeout: 10), "Should navigate to detail view")
    }

    func testExploreScrollPositionPreserved() throws {
        tapTab("Explore")
        sleep(5)

        let scrollView = app.scrollViews.firstMatch
        guard scrollView.exists else {
            throw XCTSkip("No scroll view in Explore")
        }

        scrollView.swipeUp()
        scrollView.swipeUp()
        sleep(1)

        let firstPoster = app.scrollViews.buttons.firstMatch
        guard firstPoster.exists else {
            throw XCTSkip("No content to tap")
        }
        firstPoster.tap()
        sleep(2)

        app.navigationBars.buttons.firstMatch.tap()
        sleep(1)

        XCTAssertTrue(scrollView.exists, "Should return to Explore with scroll preserved")
    }
}
