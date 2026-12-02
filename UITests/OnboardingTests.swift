import XCTest

/// Connects a fresh app to a server and records what its sign-in offers.
///
/// Needs `DINNERTIME_SERVER` in the environment and an app that is not connected yet; otherwise the test is skipped.
@MainActor
final class OnboardingTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launch()
    }

    func testSignInShowsWhatTheServerOffers() throws {
        let address = app.textFields["server-address"]
        guard let server = ProcessInfo.processInfo.environment["DINNERTIME_SERVER"], address.waitForExistence(timeout: Self.timeout) else {
            throw XCTSkip("Set DINNERTIME_SERVER and start with an app that is not connected.")
        }
        record("Server setup")
        address.tap()
        address.typeText(server + "\n")

        let provider = app.buttons["sign-in-provider"]
        let username = app.textFields["username"]
        let offered = NSPredicate { _, _ in provider.exists || username.exists }
        _ = XCTWaiter().wait(for: [expectation(for: offered, evaluatedWith: nil)], timeout: Self.timeout * 2)
        XCTAssertTrue(provider.exists || username.exists, "The sign-in offers nothing")
        record("Sign in")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
