import XCTest

/// Settles expired stock and says that a staple runs low, against a real server.
///
/// The pantry of the account has to hold stock whose day has passed and a confirmed staple. The test is
/// skipped where it does not.
@MainActor
final class PantryTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testExpiredStockIsAskedAboutAndAStapleRunsLow() throws {
        try TestAccount.fromEnvironment().signInIfNeeded(to: app)
        app.tabBars.buttons["Pantry"].tap()
        let gone = app.buttons.matching(identifier: "Gone")
        guard gone.firstMatch.waitForExistence(timeout: Self.timeout) else {
            throw XCTSkip("The pantry holds nothing that expired.")
        }
        record("Expired")
        gone.firstMatch.tap()

        let low = app.buttons["Low"].firstMatch
        for _ in 0..<12 where !low.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(low.isHittable, "The pantry shows no staples")
        low.tap()
        XCTAssertTrue(low.waitForExistence(timeout: Self.timeout))
        record("Staples")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
