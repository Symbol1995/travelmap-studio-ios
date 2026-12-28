import XCTest

/// Captures genuine App Store screenshots from the running app in English, German and Arabic.
/// Screens: 01 home, 02 sample trip editor (animated route preview), 03 style and export format,
/// 04 route stops, 05 export screen after a real HD render.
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
        snap("\(language)_01_home")

        if language == "en" {
            let proBtn = app.buttons["proButton"]
            XCTAssertTrue(proBtn.waitForExistence(timeout: 10), "Pro button did not appear")
            proBtn.tap()
            let restoreBtn = app.buttons["restorePurchasesButton"]
            XCTAssertTrue(restoreBtn.waitForExistence(timeout: 15), "Paywall did not appear")
            sleep(2)
            snap("en_06_paywall")
            let closeBtn = app.buttons["closePaywallButton"]
            XCTAssertTrue(closeBtn.waitForExistence(timeout: 5), "Close paywall button did not appear")
            closeBtn.tap()
            XCTAssertTrue(sample.waitForExistence(timeout: 10), "Did not return to home screen")
        }

        sample.tap()
        let title = app.textFields["tripTitleField"]
        XCTAssertTrue(title.waitForExistence(timeout: 20), "Trip editor did not appear")
        // Let the preview render a mid-route frame.
        sleep(4)
        snap("\(language)_02_editor")

        let list = app.collectionViews.firstMatch.exists ? app.collectionViews.firstMatch : app.tables.firstMatch
        list.swipeUp()
        sleep(2)
        snap("\(language)_03_style_format")

        list.swipeUp()
        sleep(2)
        snap("\(language)_04_stops")

        let exportButton = app.buttons["exportButton"]
        var attempts = 0
        while !(exportButton.exists && exportButton.isHittable) && attempts < 5 {
            list.swipeUp()
            sleep(1)
            attempts += 1
        }
        XCTAssertTrue(exportButton.exists && exportButton.isHittable, "Export button not reachable")
        exportButton.tap()

        // A confirmation dialog exposes the action both in the sheet and in its accessibility container.
        let cont = app.buttons.matching(identifier: "continueToPreviewButton").firstMatch
        if cont.waitForExistence(timeout: 8) {
            cont.tap()
        } else {
            let sheets = app.sheets.buttons
            XCTAssertTrue(sheets.firstMatch.waitForExistence(timeout: 5), "Export confirmation did not appear")
            sheets.element(boundBy: sheets.count - 1).tap()
        }

        let render = app.buttons["renderButton"]
        XCTAssertTrue(render.waitForExistence(timeout: 20), "Export screen did not appear")
        sleep(3)
        render.tap()
        let share = app.buttons["shareButton"]
        XCTAssertTrue(share.waitForExistence(timeout: 300), "Rendered video / share button did not appear")
        sleep(3)
        snap("\(language)_05_export")
    }

    private func snap(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
