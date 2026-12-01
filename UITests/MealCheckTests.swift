import XCTest

/// Moves a meal of today that was not cooked to another day, against a real server.
///
/// The account has to be asked about a meal of today by now, and something that meal uses has to expire
/// in the pantry. The test is skipped where nothing is asked.
@MainActor
final class MealCheckTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testMoveSingleMealDespiteSpoilage() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app)
        app.tabBars.buttons["Recipes"].tap()
        let notCooked = app.buttons["Not cooked today"].firstMatch
        guard notCooked.waitForExistence(timeout: Self.timeout) else {
            throw XCTSkip("The account is not asked about a meal of today.")
        }
        notCooked.tap()

        let moveAnyway = app.buttons["Move anyway"]
        XCTAssertTrue(moveAnyway.waitForExistence(timeout: Self.timeout), "No hint about ingredients that expire")
        record("Hint about spoiled ingredients")

        moveAnyway.tap()
        XCTAssertTrue(notCooked.waitForNonExistence(timeout: Self.timeout), "The dish is still asked about after it moved")
        record("Dish moved")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
