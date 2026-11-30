import XCTest

/// Server and credentials the UI tests sign in with.
struct TestAccount {
    private static let timeout: TimeInterval = 20

    let server: String
    let username: String
    let password: String

    /// Reads the account from the environment and skips the test when it is incomplete.
    static func fromEnvironment() throws -> TestAccount {
        let environment = ProcessInfo.processInfo.environment

        guard
            let server = environment["DINNERTIME_SERVER"],
            let username = environment["DINNERTIME_USERNAME"],
            let password = environment["DINNERTIME_PASSWORD"]
        else {
            throw XCTSkip("Set DINNERTIME_SERVER, DINNERTIME_USERNAME and DINNERTIME_PASSWORD to run the UI tests.")
        }

        return TestAccount(server: server, username: username, password: password)
    }

    /// Connects to the server and signs in where the app still asks for it, then waits for the tabs; `record` names the screens passed.
    @MainActor
    func signInIfNeeded(to app: XCUIApplication, record: (String) -> Void = { _ in }) {
        let address = app.textFields["server-address"]
        let username = app.textFields["username"]

        if address.waitForExistence(timeout: 5) {
            address.tap()
            address.typeText(server)
            app.buttons["Connect"].tap()
            allowLocalNetworkAccess()
            record("Server setup")
        }

        if username.waitForExistence(timeout: Self.timeout) {
            username.tap()
            username.typeText(self.username)
            app.secureTextFields["password"].tap()
            app.secureTextFields["password"].typeText(password)
            record("Sign in")
            app.buttons["Sign in"].tap()
        }

        _ = app.tabBars.firstMatch.waitForExistence(timeout: Self.timeout * 2)
    }

    /// Plans a lunch for today through the API, the way another device of the household would.
    ///
    /// Needs `DINNERTIME_TOKEN` and `DINNERTIME_RECIPE_ID` in the environment and skips the test without them.
    func planLunchToday() async throws {
        let environment = ProcessInfo.processInfo.environment

        guard let token = environment["DINNERTIME_TOKEN"], let recipe = environment["DINNERTIME_RECIPE_ID"].flatMap(Int.init), let url = URL(string: "\(server)/api/v1/meal-plan") else {
            throw XCTSkip("Set DINNERTIME_TOKEN and DINNERTIME_RECIPE_ID to change the plan from outside the app.")
        }

        let today = Date.now.formatted(.iso8601.year().month().day().dateSeparator(.dash))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["date": today, "meal": "lunch", "recipe_id": recipe, "servings": 2])
        let (_, response) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 201, "The server did not plan the lunch")
    }

    /// Confirms the system prompt that appears on the first request to a server in the home network.
    @MainActor
    private func allowLocalNetworkAccess() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons["Allow"]

        if allow.waitForExistence(timeout: 5) {
            allow.tap()
        }
    }
}
