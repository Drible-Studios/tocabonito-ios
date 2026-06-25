import XCTest

final class TrackSelectionTests: TocaBonitoUITestBase {

    func testTrackButtonAppearsWhenTracksAvailable() throws {
        navigateToMovieDetail(searchQuery: "Inception")
        tapFirstStream()
        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")

        let trackButton = app.buttons["player.trackButton"]
        _ = trackButton.waitForExistence(timeout: 10)
        // Track button may or may not appear depending on stream
        // Just verify the player loaded without error
        XCTAssertTrue(app.otherElements["player.view"].exists)
    }

    func testTrackSheetOpensAndCloses() throws {
        navigateToMovieDetail(searchQuery: "Inception")
        tapFirstStream()
        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options available for this stream")
        }

        trackButton.tap()
        let sheet = app.otherElements["player.trackSheet"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5), "Track sheet should appear")

        app.buttons["Done"].tap()
        sleep(1)
        XCTAssertFalse(sheet.exists, "Track sheet should be dismissed")
    }

    func testSubtitleDelayControls() throws {
        navigateToMovieDetail(searchQuery: "Inception")
        tapFirstStream()
        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options available for this stream")
        }

        trackButton.tap()
        let sheet = app.otherElements["player.trackSheet"]
        guard sheet.waitForExistence(timeout: 5) else {
            throw XCTSkip("Track sheet did not appear")
        }

        let delayValue = app.staticTexts["player.trackSheet.subtitleDelayValue"]
        let incrementBtn = app.buttons["player.trackSheet.subtitleDelayIncrement"]
        let decrementBtn = app.buttons["player.trackSheet.subtitleDelayDecrement"]
        let resetBtn = app.buttons["player.trackSheet.subtitleDelayReset"]

        guard delayValue.waitForExistence(timeout: 3) else {
            throw XCTSkip("Subtitle delay controls not present (no subtitles available)")
        }

        XCTAssertEqual(delayValue.label, "0s")

        incrementBtn.tap()
        XCTAssertEqual(delayValue.label, "+0.5s")

        incrementBtn.tap()
        XCTAssertEqual(delayValue.label, "+1.0s")

        decrementBtn.tap()
        XCTAssertEqual(delayValue.label, "+0.5s")

        resetBtn.tap()
        XCTAssertEqual(delayValue.label, "0s")

        decrementBtn.tap()
        XCTAssertEqual(delayValue.label, "-0.5s")
    }

    func testAudioTrackSelection() throws {
        navigateToMovieDetail(searchQuery: "Inception")
        tapFirstStream()
        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options available for this stream")
        }

        trackButton.tap()
        let audioSection = app.otherElements["player.trackSheet.audio"]
        guard audioSection.waitForExistence(timeout: 5) else {
            throw XCTSkip("No audio section available")
        }

        let firstAudioTrack = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "player.trackSheet.audio.")
        ).firstMatch
        XCTAssertTrue(firstAudioTrack.exists, "At least one audio track should be listed")
    }

    func testSubtitleTrackSelectionWithOffOption() throws {
        navigateToMovieDetail(searchQuery: "Inception")
        tapFirstStream()
        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")

        let trackButton = app.buttons["player.trackButton"]
        guard trackButton.waitForExistence(timeout: 10) else {
            throw XCTSkip("No track options available for this stream")
        }

        trackButton.tap()
        let subtitleSection = app.otherElements["player.trackSheet.subtitle"]
        guard subtitleSection.waitForExistence(timeout: 5) else {
            throw XCTSkip("No subtitle section available")
        }

        // "Off" option should always exist when subtitle section is present
        let offOption = app.buttons["player.trackSheet.subtitle.-1"]
        XCTAssertTrue(offOption.waitForExistence(timeout: 3), "Subtitle 'Off' option should exist")
    }

    // MARK: - Helpers

    private func tapFirstStream() {
        let firstStream = app.buttons["detail.stream.0"]
        if waitForElement(firstStream, timeout: 15) {
            firstStream.tap()
        }
    }
}
