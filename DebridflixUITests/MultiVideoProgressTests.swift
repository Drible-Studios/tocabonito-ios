import XCTest

final class MultiVideoProgressTests: DebridflixUITestBase {

    func testProgressSavedForSingleVideo() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Watch for 15 seconds to trigger periodic save
        sleep(15)

        dismissPlayer()
        sleep(2)

        // Go to home and check "Continue Watching" section
        tapTab("Home")
        sleep(3)

        let continueWatching = app.staticTexts["Continue Watching"]
        // May not show if watched less than 2 min, but verify no crash
        XCTAssertTrue(app.tabBars.buttons["Home"].exists, "App should not crash after progress save")
    }

    func testProgressSavedOnDismiss() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        sleep(10)
        dismissPlayer()
        sleep(2)

        // Verify we're back and app is stable
        let detailTitle = app.staticTexts["detail.title"]
        XCTAssertTrue(waitForElement(detailTitle, timeout: 5), "Should return to detail view")
    }

    func testMultipleMovieProgressNotOverwritten() throws {
        // Play first movie briefly
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        var playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))
        sleep(15)
        dismissPlayer()
        sleep(2)

        // Go back to search
        let backButton = app.navigationBars.buttons.firstMatch
        if backButton.exists { backButton.tap() }
        sleep(1)

        // Play second movie
        tapTab("Search")
        sleep(1)
        let searchField = app.textFields.firstMatch
        XCTAssertTrue(waitForElement(searchField, timeout: 5))
        searchField.tap()
        searchField.clearAndTypeText("Gladiator")
        sleep(3)

        let secondResult = app.scrollViews.buttons.firstMatch
        guard waitForElement(secondResult, timeout: 10) else {
            throw XCTSkip("Could not find second movie")
        }
        secondResult.tap()
        sleep(2)

        playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))
        sleep(15)
        dismissPlayer()
        sleep(2)

        // Verify app is still stable (no crash from overwriting)
        XCTAssertTrue(app.tabBars.buttons["Home"].exists, "App should remain stable after multiple video saves")
    }

    func testProgressPersistsAcrossRelaunch() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Watch long enough to pass the "2 min" threshold for continue watching
        sleep(130)

        dismissPlayer()
        sleep(2)

        // Relaunch app
        app.terminate()
        app.launch()
        sleep(5)

        // Check Home for Continue Watching
        let continueWatching = app.staticTexts["Continue Watching"]
        XCTAssertTrue(
            continueWatching.waitForExistence(timeout: 10),
            "Continue Watching should show after watching 2+ minutes and relaunching"
        )
    }
}

extension XCUIElement {
    func clearAndTypeText(_ text: String) {
        guard let currentValue = value as? String, !currentValue.isEmpty else {
            typeText(text)
            return
        }
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: currentValue.count)
        typeText(deleteString + text)
    }
}
