import XCTest

/// Watches the plan follow changes made elsewhere, against a real server.
///
/// Besides the account of the walkthrough the test runner needs `DINNERTIME_TOKEN`, an API token of that
/// account, and `DINNERTIME_RECIPE_ID`, a recipe to plan.
@MainActor
final class PlanTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testPlanFollowsChangesMadeElsewhere() async throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app)
        app.tabBars.buttons["Plan"].tap()
        XCTAssertTrue(app.collectionViews.firstMatch.waitForExistence(timeout: Self.timeout), "The plan did not open")
        let before = app.collectionViews.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Lunch")).count

        try await account.planLunchToday()

        let lunches = app.collectionViews.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Lunch"))
        let appeared = expectation(for: NSPredicate { _, _ in lunches.count > before }, evaluatedWith: nil)
        await fulfillment(of: [appeared], timeout: 45)
        record("After a change elsewhere")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
