import XCTest

final class ControlsVisibilityTests: DebridflixUITestBase {

    func testControlsAppearOnFirstTapAfterHide() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Wait for controls to auto-hide (4 seconds + buffer)
        sleep(6)

        // Verify controls are hidden
        let seekFwd = app.buttons["player.seekForward"]
        XCTAssertFalse(seekFwd.isHittable, "Controls should be hidden after auto-hide")

        // Tap to show controls
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        // Controls should reappear
        XCTAssertTrue(seekFwd.exists && seekFwd.isHittable, "Controls MUST reappear after tap")

        dismissPlayer()
    }

    func testControlsToggleMultipleTimes() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        let playerView = app.otherElements["player.view"]
        let seekFwd = app.buttons["player.seekForward"]

        // Toggle controls on/off multiple times
        for i in 0..<3 {
            // Wait for auto-hide
            sleep(5)
            XCTAssertFalse(seekFwd.isHittable, "Controls should be hidden (iteration \(i))")

            // Tap to show
            playerView.tap()
            sleep(1)
            XCTAssertTrue(seekFwd.exists, "Controls should appear on tap (iteration \(i))")
        }

        dismissPlayer()
    }

    func testTapShowsControlsDuringBuffering() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Seek far ahead to likely trigger buffering
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        // Multiple seeks forward
        let seekFwd = app.buttons["player.seekForward"]
        for _ in 0..<5 {
            if seekFwd.exists { seekFwd.tap() }
            sleep(1)
        }

        // Wait for controls to hide
        sleep(6)

        // Tap again - controls should appear regardless of buffering state
        playerView.tap()
        sleep(1)
        XCTAssertTrue(seekFwd.exists, "Controls should appear even during buffering")

        dismissPlayer()
    }

    func testPlayPauseButtonAccessibleAfterControlsReappear() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Wait for controls to hide
        sleep(6)

        // Tap to show
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        // Interact with play/pause
        let playPause = app.buttons["player.playPause"]
        XCTAssertTrue(playPause.exists && playPause.isHittable, "Play/pause should be tappable")
        playPause.tap()

        // Verify pause worked (time stops)
        sleep(1)
        let timeLabel = app.staticTexts["player.currentTime"]
        let t1 = timeLabel.label
        sleep(3)
        let t2 = timeLabel.label
        XCTAssertEqual(t1, t2, "Pause should work via controls after tap-to-show")

        dismissPlayer()
    }
}
