import XCTest

@MainActor
final class SprintTriageUITests: XCTestCase {
    func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Fix VoiceOver onboarding"].waitForExistence(timeout: 15))
        return app
    }

    func capture(_ label: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = label
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testScopeAndEvidence() {
        let app = launch()
        capture("Plan")
        app.buttons["1 day"].tap()
        XCTAssertTrue(app.staticTexts["Reproduce the blocker"].waitForExistence(timeout: 5))
        capture("Investigation")
        let evidence = app.switches["evidence"].firstMatch
        XCTAssertTrue(evidence.exists)
        evidence.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["Request evidence"].waitForExistence(timeout: 5))
        app.buttons["review"].tap()
        XCTAssertTrue(app.buttons["approve"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["approve"].isEnabled)
        app.buttons["done"].tap()
        app.buttons["language"].tap()
        XCTAssertTrue(app.staticTexts["طلب دليل"].waitForExistence(timeout: 5))
        capture("Arabic")
    }

    func testReviewAndUndo() {
        let app = launch()
        app.buttons["feedback"].tap()
        XCTAssertTrue(app.staticTexts["F07"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["F08"].exists)
        capture("Feedback")
        app.buttons["done"].tap()
        app.buttons["review"].tap()
        XCTAssertTrue(app.buttons["approve"].waitForExistence(timeout: 5))
        app.buttons["approve"].tap()
        XCTAssertTrue(app.staticTexts["Ticket saved"].waitForExistence(timeout: 6))
        capture("Saved")
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["Fix VoiceOver onboarding"].waitForExistence(timeout: 5))
    }
}
