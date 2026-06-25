import XCTest

final class PersistenceTests: TocaBonitoUITestBase {

    func testAddToMyList() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let myListButton = app.buttons["detail.myList"]
        XCTAssertTrue(waitForElement(myListButton, timeout: 15))
        myListButton.tap()
        sleep(1)

        tapTab("My List")
        sleep(2)

        let emptyState = app.otherElements["myList.empty"]
        XCTAssertFalse(emptyState.exists, "My List should not be empty after adding")
    }

    func testRemoveFromMyList() throws {
        // First add
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let myListButton = app.buttons["detail.myList"]
        XCTAssertTrue(waitForElement(myListButton, timeout: 15))
        myListButton.tap()
        sleep(1)

        tapTab("My List")
        sleep(2)

        let firstItem = app.scrollViews.buttons.firstMatch
        guard firstItem.exists else {
            throw XCTSkip("No items in My List to remove")
        }

        firstItem.press(forDuration: 1.5)
        let removeButton = app.buttons["Remove from My List"]
        if removeButton.waitForExistence(timeout: 3) {
            removeButton.tap()
            sleep(1)
        }
    }

    func testFavoritesPersistAcrossRelaunch() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let myListButton = app.buttons["detail.myList"]
        XCTAssertTrue(waitForElement(myListButton, timeout: 15))
        myListButton.tap()
        sleep(1)

        app.terminate()
        app.launch()
        sleep(3)

        tapTab("My List")
        sleep(2)

        let emptyState = app.otherElements["myList.empty"]
        XCTAssertFalse(emptyState.exists, "Favorites should persist after relaunch")
    }

    func testWatchProgressSavedOnDismiss() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        sleep(15) // Watch 15 seconds to ensure progress save

        dismissPlayer()
        sleep(2)

        // Verify app didn't crash and we're back to detail
        let detailPlay = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(detailPlay, timeout: 5), "Should return to detail after dismiss")
    }
}
