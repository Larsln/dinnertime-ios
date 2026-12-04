import XCTest

/// Cooks a planned meal and lets the pantry follow, against a real server.
///
/// The plan of today has to hold a meal named by `DINNERTIME_MEAL` whose recipe uses the products
/// `DINNERTIME_USED` and `DINNERTIME_UNUSED`, both in the pantry. The test is skipped without them.
@MainActor
final class CookingTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testCheckingOffWhileCookingAsksAboutTheRest() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let meal = environment["DINNERTIME_MEAL"], let used = environment["DINNERTIME_USED"], let unused = environment["DINNERTIME_UNUSED"] else {
            throw XCTSkip("Set DINNERTIME_MEAL, DINNERTIME_USED and DINNERTIME_UNUSED.")
        }
        try TestAccount.fromEnvironment().signInIfNeeded(to: app)
        app.tabBars.buttons["Plan"].tap()
        let entry = app.staticTexts[meal].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: Self.timeout), "The meal is not planned")
        entry.tap()

        let check = app.buttons["\(used) used"]
        for _ in 0..<4 where !check.waitForExistence(timeout: 4) {
            app.swipeUp()
        }
        record("Recipe of the meal")
        XCTAssertTrue(check.exists, "The ingredients cannot be checked off")
        check.tap()
        record("Checked off")

        app.buttons["cooking-done"].tap()
        let rest = app.switches.firstMatch
        XCTAssertTrue(rest.waitForExistence(timeout: Self.timeout), "The line that was not checked off is not asked about")
        XCTAssertTrue(app.staticTexts[unused].exists, "The open line is not named")
        rest.switches.firstMatch.tap()
        record("Asked about the rest")
        app.buttons["Take from pantry"].tap()

        XCTAssertTrue(app.navigationBars["How was the meal?"].waitForExistence(timeout: Self.timeout), "The meal cannot be rated after cooking")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["cooking-done"].waitForNonExistence(timeout: Self.timeout), "A cooked meal can still be cooked")

        app.tabBars.buttons["Pantry"].tap()
        XCTAssertTrue(app.staticTexts["Use up leftovers"].waitForExistence(timeout: Self.timeout), "The pantry names no leftovers")
        record("Leftovers")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
