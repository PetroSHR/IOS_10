import XCTest

final class PetroUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testMainScreenShowsCoreAndLab9Actions() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["newJokeButton"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["addToCalendarButton"].exists)
        XCTAssertTrue(app.buttons["sendFactEmailButton"].exists)
        XCTAssertTrue(app.buttons["favoritesButton"].exists)
        XCTAssertTrue(app.buttons["settingsButton"].exists)
    }

    func testSettingsScreenShowsLanguagePicker() {
        let app = XCUIApplication()
        app.launch()

        let settingsButton = app.buttons["settingsButton"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        let languagePicker = app.descendants(matching: .any)
            .matching(identifier: "appLanguagePicker")
            .firstMatch
        XCTAssertTrue(languagePicker.waitForExistence(timeout: 5))
    }
}
