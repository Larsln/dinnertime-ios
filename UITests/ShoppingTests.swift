import XCTest

/// Checks a generic product off as one of its kinds, against a real server.
///
/// The shopping list of the account has to hold an open item named by `DINNERTIME_GENERIC`, a generic product,
/// with the kind `DINNERTIME_KIND` to choose.
@MainActor
final class ShoppingTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testGenericItemAsksForItsKind() throws {
        let account = try TestAccount.fromEnvironment()
        let environment = ProcessInfo.processInfo.environment
        guard let generic = environment["DINNERTIME_GENERIC"], let kind = environment["DINNERTIME_KIND"] else {
            throw XCTSkip("Set DINNERTIME_GENERIC and DINNERTIME_KIND to name the item to check off.")
        }

        account.signInIfNeeded(to: app)
        app.tabBars.buttons["Shopping"].tap()

        let tile = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", generic)).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: Self.timeout), "The list has no item for the generic product")
        tile.tap()

        let choice = app.buttons[kind]
        XCTAssertTrue(choice.waitForExistence(timeout: Self.timeout), "The kinds are not offered")
        record("Kinds to choose from")
        choice.tap()

        let settled = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", generic, kind)).firstMatch
        XCTAssertTrue(settled.waitForExistence(timeout: Self.timeout), "The item does not name the kind that was taken")
        record("Checked off as a kind")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
