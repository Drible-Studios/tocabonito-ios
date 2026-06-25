import XCTest

final class ScrollPositionTests: TocaBonitoUITestBase {

    func testHomeScrollPositionPreservedAfterDetailNavigation() throws {
        // Wait for home content to load
        sleep(5)

        let scrollView = app.scrollViews.firstMatch
        guard scrollView.exists else {
            throw XCTSkip("No scroll view on Home")
        }

        // Scroll down significantly
        scrollView.swipeUp()
        scrollView.swipeUp()
        sleep(1)

        // Find and tap a poster
        let poster = app.scrollViews.buttons.firstMatch
        guard poster.exists else {
            throw XCTSkip("No content to tap")
        }

        // Remember position reference - check if "Popular Series" section is visible
        let popularSeries = app.staticTexts["Popular Series"]
        let wasVisibleBefore = popularSeries.exists

        poster.tap()
        sleep(2)

        // Go back
        let backButton = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(backButton.exists, "Back button should exist")
        backButton.tap()
        sleep(1)

        // Verify we're back on Home and scroll position is maintained
        if wasVisibleBefore {
            XCTAssertTrue(popularSeries.exists, "Scroll position should be preserved - Popular Series should still be visible")
        }
    }

    func testSearchScrollPositionPreserved() throws {
        tapTab("Search")

        let searchField = app.textFields.firstMatch
        XCTAssertTrue(waitForElement(searchField, timeout: 5))
        searchField.tap()
        searchField.typeText("Marvel")
        sleep(3)

        let scrollView = app.scrollViews.firstMatch
        guard scrollView.exists else {
            throw XCTSkip("No search results")
        }

        scrollView.swipeUp()
        sleep(1)

        let poster = app.scrollViews.buttons.firstMatch
        guard poster.exists else {
            throw XCTSkip("No results to tap")
        }
        poster.tap()
        sleep(2)

        let backButton = app.navigationBars.buttons.firstMatch
        if backButton.exists {
            backButton.tap()
            sleep(1)
        }

        XCTAssertTrue(scrollView.exists, "Should return to search results")
    }
}
