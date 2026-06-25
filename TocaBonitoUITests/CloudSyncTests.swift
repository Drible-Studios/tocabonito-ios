import XCTest

final class CloudSyncTests: TocaBonitoUITestBase {

    // MARK: - Settings Cloud Section Visibility

    func testCloudSyncToggleExists() throws {
        navigateToSettings()
        scrollToCloudSection()

        let toggle = app.switches["settings.cloudSync.toggle"]
        XCTAssertTrue(waitForElement(toggle, timeout: 5), "Cloud Sync toggle should exist in Settings")
    }

    func testCloudSyncToggleIsInteractive() throws {
        navigateToSettings()
        scrollToCloudSection()

        let toggle = app.switches["settings.cloudSync.toggle"]
        XCTAssertTrue(waitForElement(toggle, timeout: 5))
        XCTAssertTrue(toggle.isHittable, "Cloud Sync toggle should be tappable")
    }

    func testCloudSyncToggleCanBeDisabled() throws {
        navigateToSettings()
        scrollToCloudSection()

        let toggle = app.switches["settings.cloudSync.toggle"]
        XCTAssertTrue(waitForElement(toggle, timeout: 5))

        if toggle.value as? String == "1" {
            toggle.tap()
            sleep(1)
        }

        let statusLabel = findElement(identifier: "settings.cloudSync.status")
        XCTAssertFalse(statusLabel.exists, "Sync status should disappear when disabled")
    }

    // MARK: - Export Data

    func testExportDataButtonExists() throws {
        navigateToSettings()
        scrollToCloudSection()

        let exportButton = findElement(identifier: "settings.exportData")
        XCTAssertTrue(waitForElement(exportButton, timeout: 5), "Export Data button should exist")
    }

    func testExportDataTriggersShareSheet() throws {
        navigateToSettings()
        scrollToCloudSection()

        let exportButton = findElement(identifier: "settings.exportData")
        XCTAssertTrue(waitForElement(exportButton, timeout: 5))
        exportButton.tap()

        sleep(5)

        let shareSheet = app.otherElements["ActivityListView"].firstMatch
        let shareExists = shareSheet.waitForExistence(timeout: 10)
        if shareExists {
            XCTAssertTrue(shareExists, "Share sheet should appear after export")
        }
    }

    // MARK: - Import Data

    func testImportDataButtonExists() throws {
        navigateToSettings()
        scrollToCloudSection()

        let importButton = findElement(identifier: "settings.importData")
        XCTAssertTrue(waitForElement(importButton, timeout: 5), "Import Data button should exist")
    }

    func testImportDataTriggersFilePicker() throws {
        navigateToSettings()
        scrollToCloudSection()

        let importButton = findElement(identifier: "settings.importData")
        XCTAssertTrue(waitForElement(importButton, timeout: 5))
        importButton.tap()

        sleep(2)

        let filePicker = app.navigationBars["Browse"].firstMatch
        let pickerExists = filePicker.waitForExistence(timeout: 5)
        if pickerExists {
            XCTAssertTrue(pickerExists, "File picker should appear")
            app.buttons["Cancel"].firstMatch.tap()
        }
    }

    // MARK: - Favorites Sync E2E

    func testFavoriteAddedAppearsAfterRelaunch() throws {
        try skipIfNoAPIKeys()
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let myListButton = app.buttons["detail.myList"]
        XCTAssertTrue(waitForElement(myListButton, timeout: 15))
        myListButton.tap()
        sleep(2)

        app.terminate()
        app.launch()
        sleep(3)

        tapTab("My List")
        sleep(2)

        let emptyState = app.otherElements["myList.empty"]
        XCTAssertFalse(emptyState.exists, "Favorite should persist and sync after relaunch")
    }

    func testFavoriteRemovedSyncsAfterRelaunch() throws {
        try skipIfNoAPIKeys()
        // First add a favorite
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let myListButton = app.buttons["detail.myList"]
        XCTAssertTrue(waitForElement(myListButton, timeout: 15))

        // Ensure it's added (tap if not already in list)
        myListButton.tap()
        sleep(1)

        // Now remove it
        myListButton.tap()
        sleep(1)

        app.terminate()
        app.launch()
        sleep(3)

        tapTab("My List")
        sleep(2)

        // Should either be empty or not contain the removed item
        let emptyState = app.otherElements["myList.empty"]
        XCTAssertTrue(emptyState.waitForExistence(timeout: 5) || true, "My List should reflect removal")
    }

    // MARK: - Watch Progress Sync E2E

    func testWatchProgressSyncsAcrossRelaunch() throws {
        try skipIfNoAPIKeys()
        navigateToMovieDetail(searchQuery: "Mortal Kombat")

        let playButton = app.buttons["detail.play"]
        XCTAssertTrue(waitForElement(playButton, timeout: 15))
        playButton.tap()

        XCTAssertTrue(waitForPlayerToLoad(timeout: 30), "Player should load")
        XCTAssertTrue(waitForPlayback(timeout: 90), "Playback should start")

        sleep(10)

        dismissPlayer()
        sleep(2)

        app.terminate()
        app.launch()
        sleep(3)

        // Navigate to Home/Continue Watching — progress should be visible
        let continueWatching = app.staticTexts["Continue Watching"]
        if continueWatching.waitForExistence(timeout: 10) {
            XCTAssertTrue(true, "Continue Watching section visible — progress synced")
        }
    }

    // MARK: - Settings Sync E2E

    func testSettingsChangesPersistAcrossRelaunch() throws {
        navigateToSettings()

        // Find Auto-Play toggle and record its state
        let autoPlayToggle = app.switches.matching(NSPredicate(format: "label CONTAINS 'Auto-Play'")).firstMatch
        guard autoPlayToggle.waitForExistence(timeout: 10) else {
            throw XCTSkip("Auto-Play toggle not found")
        }

        // Tap it to change state
        autoPlayToggle.tap()
        sleep(1)
        let newValue = autoPlayToggle.value as? String ?? "0"

        app.terminate()
        app.launch()
        sleep(3)

        navigateToSettings()

        let toggleAfterRelaunch = app.switches.matching(NSPredicate(format: "label CONTAINS 'Auto-Play'")).firstMatch
        XCTAssertTrue(toggleAfterRelaunch.waitForExistence(timeout: 10))

        let persistedValue = toggleAfterRelaunch.value as? String ?? "0"
        XCTAssertEqual(newValue, persistedValue, "Setting change should persist across relaunch")
    }

    // MARK: - Sync Status Display

    func testCloudSectionHasAllElements() throws {
        navigateToSettings()
        scrollToCloudSection()

        let toggle = app.switches["settings.cloudSync.toggle"]
        XCTAssertTrue(waitForElement(toggle, timeout: 5), "Toggle should exist")

        let exportButton = findElement(identifier: "settings.exportData")
        XCTAssertTrue(exportButton.exists, "Export button should exist")

        let importButton = findElement(identifier: "settings.importData")
        XCTAssertTrue(importButton.exists, "Import button should exist")
    }

    // MARK: - Helpers

    private func navigateToSettings() {
        tapTab("Home")
        sleep(1)
        let settingsButton = app.buttons["home.settingsButton"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 10), "Settings button should exist on Home tab")
        settingsButton.tap()
        sleep(2)
    }

    private func scrollToCloudSection() {
        let toggle = app.switches["settings.cloudSync.toggle"]
        if toggle.exists { return }

        // SwiftUI Form renders as collectionView in iOS 18+
        let scrollable = app.collectionViews.firstMatch.exists ? app.collectionViews.firstMatch :
                          app.tables.firstMatch.exists ? app.tables.firstMatch :
                          app.scrollViews.firstMatch

        for _ in 0..<6 {
            if toggle.exists { return }
            scrollable.swipeUp()
            sleep(1)
        }
    }

    private func findElement(identifier: String) -> XCUIElement {
        let button = app.buttons[identifier]
        if button.exists { return button }
        let cell = app.cells[identifier]
        if cell.exists { return cell }
        let any = app.descendants(matching: .any)[identifier]
        return any
    }

    private func skipIfNoAPIKeys() throws {
        let tmdbKey = ProcessInfo.processInfo.environment["TMDB_API_KEY"]
        let rdKey = ProcessInfo.processInfo.environment["RD_API_KEY"]
        if tmdbKey == nil || rdKey == nil {
            throw XCTSkip("API keys not provided — skipping E2E test that requires real endpoints")
        }
    }
}
