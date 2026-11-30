import XCTest

/// Walks through the app against a real server and records a screenshot of every main screen.
///
/// The server and account come from the environment of the test runner:
/// `DINNERTIME_SERVER`, `DINNERTIME_USERNAME` and `DINNERTIME_PASSWORD`.
/// With `xcodebuild` they are passed with the prefix `TEST_RUNNER_`.
/// The test is skipped when they are missing.
@MainActor
final class WalkthroughTests: XCTestCase {
    private static let tabs = ["Recipes", "Plan", "Shopping", "Pantry", "Products"]
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testSignInAndVisitEveryTab() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app, record: record)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: Self.timeout), "Tab bar did not appear after sign-in")

        for tab in Self.tabs {
            app.tabBars.buttons[tab].tap()
            waitUntilLoaded()
            record(tab)
        }
    }

    func testOpenFirstRecipe() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app, record: record)
        app.tabBars.buttons["Recipes"].tap()

        XCTAssertTrue(app.collectionViews.cells.firstMatch.waitForExistence(timeout: Self.timeout), "The recipe list is empty")
        waitUntilLoaded()
        let firstRecipe = try XCTUnwrap(
            app.collectionViews.cells.allElementsBoundByIndex.first { $0.frame.height > 60 && $0.isHittable },
            "The recipe list shows no recipe"
        )
        firstRecipe.tap()

        let ingredients = app.buttons["Ingredients"]
        for _ in 0..<4 where !ingredients.waitForExistence(timeout: 3) {
            app.swipeUp()
        }
        XCTAssertTrue(ingredients.exists, "The recipe did not open")
        waitUntilLoaded()
        record("Recipe detail")

        app.buttons["Method"].tap()
        record("Recipe method")

        app.buttons["Actions"].tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: Self.timeout), "The recipe offers no editing")
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit recipe"].waitForExistence(timeout: Self.timeout), "The recipe editor did not open")
        waitUntilLoaded()
        record("Recipe editor")
        app.buttons["Cancel"].tap()
    }

    func testOpenImports() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app, record: record)
        app.tabBars.buttons["Recipes"].tap()
        app.buttons["Import"].firstMatch.tap()

        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: Self.timeout), "The import screen did not open")
        waitUntilLoaded()
        record("Imports")
        app.buttons["Done"].tap()
    }

    func testSwitchProductLists() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app, record: record)
        app.tabBars.buttons["Products"].tap()

        for list in ["All", "Tools", "Stores"] {
            app.buttons[list].tap()
            XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: Self.timeout), "\(list) cannot be searched")
            waitUntilLoaded()
            record(list)
        }
    }

    func testOpenShoppingItemDetails() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app, record: record)
        app.tabBars.buttons["Shopping"].tap()
        waitUntilLoaded()

        let tile = app.scrollViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Käse")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: Self.timeout), "The shopping list has no tile to press")
        app.swipeUp()
        app.swipeDown()
        XCTAssertTrue(tile.isHittable, "Scrolling the list moved or checked the tile")
        tile.press(forDuration: 0.4)
        sleep(1)
        record("Shopping item details")

        let note = app.staticTexts["Note"]
        for _ in 0..<4 where !note.exists {
            app.swipeUp()
        }
        XCTAssertTrue(note.waitForExistence(timeout: Self.timeout), "The details offer no note")

        guard let shop = ProcessInfo.processInfo.environment["DINNERTIME_TEST_SHOP"] else {
            return
        }
        let newShop = app.buttons["New shop"].firstMatch
        if newShop.waitForExistence(timeout: 2) {
            newShop.tap()
        }
        app.textFields["Shop"].tap()
        app.typeText("\(shop)\n150")
        let price = app.textFields.matching(NSPredicate(format: "placeholderValue == %@", "Price")).firstMatch
        sleep(2)
        price.tap()
        price.typeText("1.99")
        app.buttons.matching(NSPredicate(format: "label == %@", "Add")).allElementsBoundByIndex.last?.tap()

        let line = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(shop) ·")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.timeout), "The offer was not added")
        record("Offer added")
    }

    func testOpenProductEditor() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app, record: record)
        app.tabBars.buttons["Products"].tap()
        waitUntilLoaded()

        let reviewEntry = app.buttons["Edit"].firstMatch
        if reviewEntry.waitForExistence(timeout: 5) {
            reviewEntry.tap()
        } else {
            app.buttons["All"].tap()
            let firstProduct = app.collectionViews.cells.firstMatch
            XCTAssertTrue(firstProduct.waitForExistence(timeout: Self.timeout), "The product catalog is empty")
            firstProduct.tap()
        }

        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: Self.timeout), "The product editor did not open")
        waitUntilLoaded()
        record("Product editor")

        let everywhere = app.buttons["Everywhere"].firstMatch
        for _ in 0..<4 where !everywhere.exists {
            app.swipeUp()
        }
        XCTAssertTrue(everywhere.waitForExistence(timeout: Self.timeout), "The editor offers no entry for package sizes")
        XCTAssertTrue(app.buttons["Add"].firstMatch.exists, "The entry for package sizes has no button to add one")
        let size = app.textFields.matching(NSPredicate(format: "placeholderValue == %@", "Size")).firstMatch
        size.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: Self.timeout), "The keyboard did not open")
        record("Package size")
        app.keyboards.buttons.matching(NSPredicate(format: "label ==[c] %@", "done")).firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: Self.timeout), "The keyboard cannot be closed")
        app.navigationBars.buttons.firstMatch.tap()
    }

    private func waitUntilLoaded() {
        let spinner = app.activityIndicators.firstMatch
        let finished = NSPredicate(format: "exists == false")

        _ = XCTWaiter().wait(for: [expectation(for: finished, evaluatedWith: spinner)], timeout: Self.timeout)
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
