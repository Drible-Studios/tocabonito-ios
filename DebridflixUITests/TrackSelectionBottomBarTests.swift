import XCTest

final class TrackSelectionBottomBarTests: DebridflixUITestBase {

    // MARK: - Track Button in Bottom Bar

    func testTrackButtonAppearsInBottomBarWhenControlsShown() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 120))

        // Wait for track detection (~3s after playback starts)
        sleep(5)

        let playerView = app.otherElements["player.view"]

        // Wait for controls to auto-hide
        sleep(5)

        // Tap to show controls
        playerView.tap()
        sleep(1)

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            // Take screenshot even on skip
            let screenshot = XCUIScreen.main.screenshot()
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = "PlayerControls-NoTrackButton"
            attachment.lifetime = .keepAlways
            add(attachment)
            throw XCTSkip("No track options detected for this stream")
        }

        XCTAssertTrue(trackButton.isHittable, "Track button should be tappable")

        // Screenshot: controls visible with track button in bottom bar
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "PlayerControls-TrackButtonBottomBar"
        attachment.lifetime = .keepAlways
        add(attachment)

        dismissPlayer()
    }

    func testTrackButtonHidesWithControls() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 120))

        sleep(5)

        let playerView = app.otherElements["player.view"]

        // Show controls
        playerView.tap()
        sleep(1)

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options detected for this stream")
        }
        XCTAssertTrue(trackButton.isHittable)

        // Wait for controls to auto-hide
        sleep(6)

        // Button should not be hittable when controls are hidden
        XCTAssertFalse(trackButton.isHittable, "Track button should hide with controls")

        dismissPlayer()
    }

    // MARK: - Track Sheet Full Flow

    func testOpenTrackSheetFromBottomBar() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 120))

        sleep(5)

        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options detected for this stream")
        }

        trackButton.tap()
        sleep(1)

        let sheet = app.otherElements["player.trackSheet"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5), "Track sheet should open")

        // Screenshot: track selection sheet open
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "TrackSelectionSheet-Open"
        attachment.lifetime = .keepAlways
        add(attachment)

        // Verify audio section exists
        let audioLabel = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] 'Audio'")
        ).firstMatch
        XCTAssertTrue(audioLabel.exists, "Audio section should be visible")

        app.buttons["Done"].tap()
        sleep(1)
        XCTAssertFalse(sheet.exists, "Sheet should dismiss on Done tap")

        dismissPlayer()
    }

    func testSwitchAudioTrackFromSheet() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 120))

        sleep(5)

        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options detected for this stream")
        }

        trackButton.tap()
        sleep(1)

        // Find all audio track rows
        let audioTracks = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'player.trackSheet.audio.'")
        )
        guard audioTracks.count >= 2 else {
            let screenshot = XCUIScreen.main.screenshot()
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = "TrackSelectionSheet-SingleAudioTrack"
            attachment.lifetime = .keepAlways
            add(attachment)
            throw XCTSkip("Need at least 2 audio tracks to test switching (found \(audioTracks.count))")
        }

        // Tap second audio track
        let secondTrack = audioTracks.element(boundBy: 1)
        secondTrack.tap()
        sleep(1)

        // Screenshot: after switching audio track
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "TrackSelectionSheet-AudioSwitched"
        attachment.lifetime = .keepAlways
        add(attachment)

        app.buttons["Done"].tap()
        dismissPlayer()
    }

    func testDisableSubtitlesFromSheet() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 120))

        sleep(5)

        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options detected for this stream")
        }

        trackButton.tap()
        sleep(1)

        // Tap "Off" for subtitles
        let offOption = app.buttons["player.trackSheet.subtitle.-1"]
        guard offOption.waitForExistence(timeout: 3) else {
            throw XCTSkip("No subtitle section available")
        }

        offOption.tap()
        sleep(1)

        // Screenshot: subtitles disabled
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "TrackSelectionSheet-SubtitlesOff"
        attachment.lifetime = .keepAlways
        add(attachment)

        app.buttons["Done"].tap()
        dismissPlayer()
    }

    func testTrackButtonBelowProgressBar() throws {
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30))
        XCTAssertTrue(waitForPlayback(timeout: 120))

        sleep(5)

        let playerView = app.otherElements["player.view"]
        playerView.tap()
        sleep(1)

        let trackButton = app.buttons["player.trackButton"]
        let durationLabel = app.staticTexts["player.duration"]

        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options detected for this stream")
        }
        guard durationLabel.exists else {
            XCTFail("Duration label should exist when controls are visible")
            return
        }

        // Track button should be below the duration label (bottom bar position)
        let trackFrame = trackButton.frame
        let durationFrame = durationLabel.frame
        XCTAssertGreaterThan(
            trackFrame.midY, durationFrame.midY,
            "Track button should be positioned below the progress/duration area"
        )

        // Screenshot: position verification
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "PlayerControls-ButtonPosition"
        attachment.lifetime = .keepAlways
        add(attachment)

        dismissPlayer()
    }
}
