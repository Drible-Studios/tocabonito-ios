import XCTest

class DebridflixUITestBase: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()

        // Inject API keys via launch arguments (sets UserDefaults on launch)
        if let tmdbKey = ProcessInfo.processInfo.environment["TMDB_API_KEY"] {
            app.launchArguments += ["-debridflix_tmdb_api_key", tmdbKey]
        }
        if let rdKey = ProcessInfo.processInfo.environment["RD_API_KEY"] {
            app.launchArguments += ["-debridflix_realdebrid_api_key", rdKey]
        }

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
        let searchField = app.textFields.firstMatch
        XCTAssertTrue(waitForElement(searchField, timeout: 5), "Search text field not found")
        searchField.tap()
        searchField.typeText(searchQuery)
        sleep(3)
        let firstResult = app.buttons.matching(NSPredicate(format: "identifier CONTAINS 'poster' OR label CONTAINS[c] %@", searchQuery)).firstMatch
        if !waitForElement(firstResult, timeout: 10) {
            let anyButton = app.scrollViews.buttons.firstMatch
            XCTAssertTrue(waitForElement(anyButton, timeout: 10), "No search results found")
            anyButton.tap()
        } else {
            firstResult.tap()
        }
    }
}
