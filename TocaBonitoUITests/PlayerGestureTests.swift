import XCTest

final class PlayerGestureTests: TocaBonitoUITestBase {

    func testSwipeDownDismissesPlayer() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        dismissPlayer()
        sleep(2)

        let detailPlay = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(detailPlay, timeout: 5), "Should return to detail view after swipe dismiss")
    }

    func testPlayerControlsAppearOnTap() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        let playerView = app.otherElements["player.view"]
        playerView.tap()

        let seekForward = app.buttons["player.seekForward"]
        XCTAssertTrue(waitForElement(seekForward, timeout: 3), "Controls should appear on tap")

        dismissPlayer()
    }

    func testSeekForwardWorks() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Show controls and seek
        let playerView = app.otherElements["player.view"]
        playerView.tap()

        let seekForward = app.buttons["player.seekForward"]
        XCTAssertTrue(seekForward.exists)
        seekForward.tap()

        sleep(1)
        let timeLabel = app.staticTexts["player.currentTime"]
        XCTAssertTrue(timeLabel.exists, "Time label should still exist after seek")

        dismissPlayer()
    }
}
