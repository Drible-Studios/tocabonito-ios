import XCTest

final class PlaybackTests: TocaBonitoUITestBase {

    func testMKVPlaybackStarts() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")
        XCTAssertTrue(waitForPlayback(timeout: 90), "Playback should start within 90s")

        let timeLabel = app.staticTexts["player.currentTime"]
        let time1 = timeLabel.label
        sleep(3)
        let time2 = timeLabel.label
        XCTAssertNotEqual(time1, time2, "Time should advance during playback")

        dismissPlayer()
    }

    func testPlaybackShowsLoadingThenPlays() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        let playerView = app.otherElements["player.view"]
        XCTAssertTrue(playerView.waitForExistence(timeout: 10), "Player view should appear")

        XCTAssertTrue(waitForPlayback(timeout: 90), "Playback should eventually start")
        dismissPlayer()
    }

    func testDMCAStreamAutoSkips() throws {
        navigateToMovieDetail(searchQuery: "Super Mario")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load despite DMCA sources")
        XCTAssertTrue(waitForPlayback(timeout: 120), "Should find working source after DMCA skips")

        dismissPlayer()
    }
}
