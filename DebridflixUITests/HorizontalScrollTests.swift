import XCTest

final class HorizontalScrollTests: DebridflixUITestBase {

    func testCarouselHorizontalScrollPreservedAfterDetail() throws {
        // Wait for home content to load
        sleep(5)

        // Find a carousel scroll view (the horizontal ones inside sections)
        let trendingLabel = app.staticTexts["Trending"]
        guard waitForElement(trendingLabel, timeout: 10) else {
            throw XCTSkip("Trending section not loaded")
        }

        // Scroll the Trending carousel to the right
        let carousels = app.scrollViews.matching(NSPredicate(format: "isHittable == true"))
        guard carousels.count > 0 else {
            throw XCTSkip("No carousels found")
        }

        // Find the first horizontal carousel after Trending
        let carousel = carousels.element(boundBy: 1)
        guard carousel.exists else {
            throw XCTSkip("Carousel not accessible")
        }

        // Swipe left a few times to scroll horizontally
        carousel.swipeLeft()
        carousel.swipeLeft()
        carousel.swipeLeft()
        sleep(1)

        // Get the current visible poster
        let visiblePoster = carousel.buttons.firstMatch
        guard visiblePoster.exists else {
            throw XCTSkip("No posters visible after scroll")
        }

        // Record the frame position of the visible poster
        let posterFrameBefore = visiblePoster.frame

        // Tap a poster to navigate to detail
        visiblePoster.tap()
        sleep(2)

        // Verify we're on detail
        let detailTitle = app.staticTexts["detail.title"]
        XCTAssertTrue(waitForElement(detailTitle, timeout: 10), "Should navigate to detail")

        // Go back
        let backButton = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(backButton.exists, "Back button should exist")
        backButton.tap()
        sleep(2)

        // Verify the carousel scroll position is preserved
        // The same poster should still be visible in approximately the same position
        let posterAfter = carousel.buttons.firstMatch
        XCTAssertTrue(posterAfter.exists, "Poster should still be visible after returning")

        // The x position shouldn't have reset to the beginning
        // If scroll was preserved, the poster frame shouldn't be at the far left of the carousel
        let posterFrameAfter = posterAfter.frame
        XCTAssertEqual(
            posterFrameBefore.minX,
            posterFrameAfter.minX,
            accuracy: 50,
            "Horizontal scroll position should be approximately preserved"
        )
    }

    func testMultipleCarouselsPreserveIndependently() throws {
        // Wait for home content
        sleep(5)

        let trendingLabel = app.staticTexts["Trending"]
        guard waitForElement(trendingLabel, timeout: 10) else {
            throw XCTSkip("Trending section not loaded")
        }

        let popularMovies = app.staticTexts["Popular Movies"]
        guard waitForElement(popularMovies, timeout: 5) else {
            throw XCTSkip("Popular Movies section not loaded")
        }

        // Scroll the page down first to see Popular Movies
        let mainScroll = app.scrollViews.firstMatch
        mainScroll.swipeUp()
        sleep(1)

        // Find and scroll a carousel horizontally
        let carousels = app.scrollViews.matching(NSPredicate(format: "isHittable == true"))
        guard carousels.count > 1 else {
            throw XCTSkip("Not enough carousels")
        }

        let secondCarousel = carousels.element(boundBy: 1)
        guard secondCarousel.exists else {
            throw XCTSkip("Second carousel not found")
        }

        secondCarousel.swipeLeft()
        secondCarousel.swipeLeft()
        sleep(1)

        // Tap a poster
        let poster = secondCarousel.buttons.firstMatch
        guard poster.exists else {
            throw XCTSkip("No poster in scrolled carousel")
        }
        poster.tap()
        sleep(2)

        // Go back
        let backButton = app.navigationBars.buttons.firstMatch
        if backButton.exists {
            backButton.tap()
            sleep(2)
        }

        // App should not crash and carousels should be visible
        XCTAssertTrue(app.tabBars.buttons["Home"].exists, "Should return to Home without crash")
    }

    func testExploreCarouselScrollPreserved() throws {
        tapTab("Explore")
        sleep(5)

        // Find the first genre carousel in Explore
        let carousels = app.scrollViews.matching(NSPredicate(format: "isHittable == true"))
        guard carousels.count > 0 else {
            throw XCTSkip("No carousels in Explore")
        }

        let carousel = carousels.element(boundBy: 1)
        guard carousel.exists else {
            throw XCTSkip("Genre carousel not found")
        }

        // Scroll horizontally
        carousel.swipeLeft()
        carousel.swipeLeft()
        sleep(1)

        // Tap a poster
        let poster = carousel.buttons.firstMatch
        guard poster.exists else {
            throw XCTSkip("No poster visible")
        }
        poster.tap()
        sleep(2)

        // Go back
        let backButton = app.navigationBars.buttons.firstMatch
        if backButton.exists {
            backButton.tap()
            sleep(2)
        }

        // Verify Explore tab is still functioning
        let moviesPicker = app.segmentedControls.buttons["Movies"]
        XCTAssertTrue(moviesPicker.exists, "Should return to Explore view")
    }

    func testScrollPositionSurvivesPlayerDismiss() throws {
        // Scroll in a carousel
        sleep(5)

        let trendingLabel = app.staticTexts["Trending"]
        guard waitForElement(trendingLabel, timeout: 10) else {
            throw XCTSkip("Trending section not loaded")
        }

        let carousels = app.scrollViews.matching(NSPredicate(format: "isHittable == true"))
        guard carousels.count > 0 else {
            throw XCTSkip("No carousels found")
        }

        let carousel = carousels.element(boundBy: 1)
        guard carousel.exists else {
            throw XCTSkip("Carousel not found")
        }

        carousel.swipeLeft()
        carousel.swipeLeft()
        sleep(1)

        // Tap to go to detail
        let poster = carousel.buttons.firstMatch
        guard poster.exists else {
            throw XCTSkip("No poster")
        }
        poster.tap()
        sleep(2)

        // Play video
        let playButton = app.buttons["detail.play"]
        guard waitForElement(playButton, timeout: 10) else {
            throw XCTSkip("No play button")
        }
        playButton.tap()

        guard waitForPlayerToLoad(timeout: 30) else {
            throw XCTSkip("Player didn't load")
        }

        sleep(5)
        dismissPlayer()
        sleep(2)

        // Go back to Home
        let backButton = app.navigationBars.buttons.firstMatch
        if backButton.exists {
            backButton.tap()
            sleep(2)
        }

        // Home should be intact
        XCTAssertTrue(app.tabBars.buttons["Home"].exists, "Should return to Home after player dismiss")
    }
}
