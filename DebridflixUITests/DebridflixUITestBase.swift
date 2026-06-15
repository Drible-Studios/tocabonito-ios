import XCTest

class DebridflixUITestBase: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Helpers

    func waitForElement(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        element.waitForExistence(timeout: timeout)
    }

    func tapTab(_ tab: String) {
        app.tabBars.buttons[tab].tap()
    }

    func waitForPlayerToLoad(timeout: TimeInterval = 30) -> Bool {
        let player = app.otherElements["player.view"]
        return player.waitForExistence(timeout: timeout)
    }

    func waitForPlayback(timeout: TimeInterval = 60) -> Bool {
        let timeLabel = app.staticTexts["player.currentTime"]
        guard timeLabel.waitForExistence(timeout: timeout) else { return false }
        let predicate = NSPredicate(format: "label != '0:00'")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: timeLabel)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    func dismissPlayer() {
        let player = app.otherElements["player.view"]
        let start = player.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        let end = player.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
        start.press(forDuration: 0.1, thenDragTo: end)
    }

    func navigateToMovieDetail(searchQuery: String) {
        tapTab("Search")
        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(waitForElement(searchField))
        searchField.tap()
        searchField.typeText(searchQuery)
        sleep(2)
        let firstResult = app.scrollViews.buttons.firstMatch
        XCTAssertTrue(waitForElement(firstResult, timeout: 10))
        firstResult.tap()
    }
}
