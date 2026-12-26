import XCTest

/// Captures genuine App Store screenshots from the running app in English, German and Arabic.
/// Screens: 01 home, 02 sample trip editor (animated route preview), 03 route stops,
/// 04 style and export format, 05 export screen after a real HD render.
final class ScreenshotUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testEnglishScreenshots() throws { try capture(language: "en", locale: "en_US") }
    func testGermanScreenshots() throws { try capture(language: "de", locale: "de_DE") }
    func testArabicScreenshots() throws { try capture(language: "ar", locale: "ar_SA") }

    private func capture(language: String, locale: String) throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uitest-reset", "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launch()

        let sample = app.buttons["sampleTripButton"]
        XCTAssertTrue(sample.waitForExistence(timeout: 20), "Home screen did not appear")
        sleep(2)
        snap(app, "\(language)_01_home")

        sample.tap()
        let exportButton = app.buttons["exportButton"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 20), "Trip editor did not appear")
        sleep(3)
        snap(app, "\(language)_02_editor")

        // Scroll so the style / format / duration controls are fully visible.
        app.swipeUp()
        sleep(2)
        snap(app, "\(language)_04_style_format")

        // Scroll further to the route stops list.
        app.swipeUp()
        sleep(2)
        snap(app, "\(language)_03_stops")

        // Bring the export button back into view if needed and start the export flow.
        var attempts = 0
        while !exportButton.isHittable && attempts < 4 {
            app.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(exportButton.isHittable, "Export button not reachable")
        exportButton.tap()
        let cont = app.buttons["continueToPreviewButton"]
        if cont.waitForExistence(timeout: 5) {
            cont.tap()
        } else {
            // Confirmation dialog buttons may be exposed as generic buttons; fall back to the last button.
            let dialogButtons = app.sheets.buttons
            if dialogButtons.count > 0 { dialogButtons.element(boundBy: 0).tap() }
        }
        let render = app.buttons["renderButton"]
        XCTAssertTrue(render.waitForExistence(timeout: 20), "Export screen did not appear")
        sleep(2)
        render.tap()
        let share = app.buttons["shareButton"]
        XCTAssertTrue(share.waitForExistence(timeout: 240), "Rendered video / share button did not appear")
        sleep(3)
        snap(app, "\(language)_05_export")
    }

    private func snap(_ app: XCUIApplication, _ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
