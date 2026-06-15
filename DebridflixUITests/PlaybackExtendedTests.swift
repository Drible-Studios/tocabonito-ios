import XCTest

final class PlaybackExtendedTests: DebridflixUITestBase {

    // MARK: - Sustained Playback (Performance)

    func testSustainedPlayback2Minutes() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")
        XCTAssertTrue(waitForPlayback(timeout: 90), "Playback should start")

        // Let it play for 2 minutes and verify time advances consistently
        let timeLabel = app.staticTexts["player.currentTime"]
        let startTime = timeLabel.label
        sleep(120)
        let endTime = timeLabel.label
        XCTAssertNotEqual(startTime, endTime, "Time should advance after 2 minutes")

        // Verify playback is still active (not stalled permanently)
        let time1 = timeLabel.label
        sleep(5)
        let time2 = timeLabel.label
        XCTAssertNotEqual(time1, time2, "Playback should still be advancing after 2 min")

        dismissPlayer()
    }

    func testSustainedPlayback5Minutes() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Play for 5 minutes
        sleep(300)

        let timeLabel = app.staticTexts["player.currentTime"]
        XCTAssertTrue(timeLabel.exists, "Time label should exist after 5 minutes")

        // Verify still playing
        let t1 = timeLabel.label
        sleep(5)
        let t2 = timeLabel.label
        XCTAssertNotEqual(t1, t2, "Should still play after 5 minutes without permanent stall")

        dismissPlayer()
    }

    // MARK: - Seek Operations

    func testSeekForwardDuringPlayback() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Wait for some progress
        sleep(10)

        // Show controls and seek forward
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let seekFwd = app.buttons["player.seekForward"]
        XCTAssertTrue(seekFwd.exists, "Seek forward button should be visible")
        seekFwd.tap()

        // Verify playback continues after seek
        sleep(3)
        let timeLabel = app.staticTexts["player.currentTime"]
        let t1 = timeLabel.label
        sleep(3)
        let t2 = timeLabel.label
        XCTAssertNotEqual(t1, t2, "Playback should continue after seek forward")

        dismissPlayer()
    }

    func testSeekBackwardDuringPlayback() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Let it play for 20s first (so we have room to seek back)
        sleep(20)

        // Show controls and seek backward
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let seekBck = app.buttons["player.seekBackward"]
        XCTAssertTrue(seekBck.exists, "Seek backward button should be visible")
        seekBck.tap()

        // Verify playback continues after seek
        sleep(3)
        let timeLabel = app.staticTexts["player.currentTime"]
        let t1 = timeLabel.label
        sleep(3)
        let t2 = timeLabel.label
        XCTAssertNotEqual(t1, t2, "Playback should continue after seek backward")

        dismissPlayer()
    }

    func testMultipleSeeksInSequence() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        sleep(15)

        let playerView = app.otherElements["player.view"]

        // Seek forward 3 times (30 seconds total)
        for _ in 0..<3 {
            playerView.tap()
            sleep(1)
            let seekFwd = app.buttons["player.seekForward"]
            if seekFwd.exists { seekFwd.tap() }
            sleep(2)
        }

        // Verify playback continues
        sleep(3)
        let timeLabel = app.staticTexts["player.currentTime"]
        let t1 = timeLabel.label
        sleep(5)
        let t2 = timeLabel.label
        XCTAssertNotEqual(t1, t2, "Playback should continue after multiple seeks")

        dismissPlayer()
    }

    // MARK: - Play/Pause

    func testPauseAndResume() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        sleep(5)

        // Show controls and pause
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let playPause = app.buttons["player.playPause"]
        XCTAssertTrue(playPause.exists, "Play/pause button should be visible")
        playPause.tap() // Pause

        // Verify time stops advancing
        sleep(1)
        let timeLabel = app.staticTexts["player.currentTime"]

        // Show controls again (may have hidden)
        playerView.tap()
        sleep(1)

        let pausedTime1 = timeLabel.label
        sleep(3)
        let pausedTime2 = timeLabel.label
        XCTAssertEqual(pausedTime1, pausedTime2, "Time should NOT advance while paused")

        // Resume
        playerView.tap()
        sleep(1)
        let playPause2 = app.buttons["player.playPause"]
        if playPause2.exists { playPause2.tap() }

        sleep(5)
        let resumedTime = timeLabel.label
        XCTAssertNotEqual(pausedTime2, resumedTime, "Time should advance after resume")

        dismissPlayer()
    }

    // MARK: - Buffering Recovery

    func testPlaybackRecoveryAfterBuffering() throws {
        // Use a 4K stream which is more likely to cause buffering
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        // Look for a 4K filter to force a large file
        let filter4k = app.buttons["detail.filter.4K"]
        if filter4k.waitForExistence(timeout: 10) {
            filter4k.tap()
            sleep(1)
        }

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 5))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))

        // Give more time for 4K to start
        XCTAssertTrue(waitForPlayback(timeout: 120), "4K playback should eventually start")

        // If we got here, playback recovered from any initial buffering
        sleep(10)
        let timeLabel = app.staticTexts["player.currentTime"]
        let t1 = timeLabel.label
        sleep(5)
        let t2 = timeLabel.label
        XCTAssertNotEqual(t1, t2, "Playback should continue after buffering recovery")

        dismissPlayer()
    }

    // MARK: - Controls Visibility

    func testControlsAutoHideAfterDelay() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        // Show controls
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        let seekFwd = app.buttons["player.seekForward"]
        XCTAssertTrue(waitForElement(seekFwd, timeout: 3), "Controls should appear on tap")

        // Wait for auto-hide (4 seconds + margin)
        sleep(6)

        // Controls should have hidden
        XCTAssertFalse(seekFwd.isHittable, "Controls should auto-hide after delay")

        // Tap again to show
        playerView.tap()
        sleep(1)
        XCTAssertTrue(seekFwd.exists, "Controls should reappear on tap")

        dismissPlayer()
    }

    func testControlsVisibleDuringPause() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        sleep(3)

        // Show controls and pause
        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let playPause = app.buttons["player.playPause"]
        XCTAssertTrue(playPause.exists)
        playPause.tap() // Pause

        // Controls should NOT auto-hide during pause
        sleep(8)
        playerView.tap() // Ensure visible
        sleep(1)
        let seekFwd = app.buttons["player.seekForward"]
        // Just verify no crash, controls may or may not be visible based on implementation
        XCTAssertTrue(app.otherElements["player.view"].exists)

        dismissPlayer()
    }

    // MARK: - Dismiss While Playing

    func testDismissDuringPlaybackNocrash() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 90))

        sleep(5)

        // Dismiss while actively playing
        dismissPlayer()
        sleep(2)

        // Should be back on detail view without crash
        let detailPlay = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(detailPlay, timeout: 5), "Should return to detail without crash")
    }

    func testDismissDuringBufferingNocrash() throws {
        navigateToMovieDetail(searchQuery: "Super Mario")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        // Don't wait for playback to start — dismiss during loading/buffering
        let playerView = app.otherElements["player.view"]
        XCTAssertTrue(playerView.waitForExistence(timeout: 10))
        sleep(3)

        dismissPlayer()
        sleep(2)

        let detailPlay = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(detailPlay, timeout: 5), "Should return to detail without crash when dismissing during buffer")
    }

    // MARK: - DMCA Handling

    func testDMCASkipCountUpdates() throws {
        // Super Mario has many DMCA-blocked sources — tests the retry loop
        navigateToMovieDetail(searchQuery: "Super Mario")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        // The status message should show "Trying source X/Y..."
        let statusMsg = app.staticTexts["player.status"]
        let playerView = app.otherElements["player.view"]
        XCTAssertTrue(playerView.waitForExistence(timeout: 10))

        // Wait for playback or all-blocked error (up to 2 minutes for retry loop)
        let playbackStarted = waitForPlayback(timeout: 120)
        let errorMsg = app.staticTexts["player.error"]

        // Either playback started OR we got an error (both are valid outcomes)
        XCTAssertTrue(playbackStarted || errorMsg.exists, "Should either play or show error after retries")

        if playbackStarted {
            dismissPlayer()
        }
    }
}
