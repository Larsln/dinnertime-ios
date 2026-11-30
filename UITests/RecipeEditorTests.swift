import XCTest

/// Edits the quantity of an ingredient of the first recipe without saving, against a real server.
@MainActor
final class RecipeEditorTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testIngredientEditorEndsInputWithDone() throws {
        let account = try TestAccount.fromEnvironment()

        account.signInIfNeeded(to: app)
        app.tabBars.buttons["Recipes"].tap()
        XCTAssertTrue(app.collectionViews.cells.firstMatch.waitForExistence(timeout: Self.timeout), "The recipe list is empty")
        _ = app.activityIndicators.firstMatch.waitForNonExistence(timeout: Self.timeout)
        if app.buttons["Not now"].waitForExistence(timeout: 2) {
            app.buttons["Not now"].tap()
        }
        let recipe = try XCTUnwrap(
            app.collectionViews.cells.allElementsBoundByIndex.first { $0.frame.height > 60 && $0.isHittable && !$0.buttons["Decide together"].exists },
            "The recipe list shows no recipe"
        )
        recipe.tap()
        XCTAssertTrue(app.buttons["Actions"].waitForExistence(timeout: Self.timeout), "The recipe did not open")
        app.buttons["Actions"].tap()
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit recipe"].waitForExistence(timeout: Self.timeout), "The recipe editor did not open")

        let ingredient = app.collectionViews.buttons.matching(identifier: "ingredient-line").firstMatch
        for _ in 0..<4 where !ingredient.exists {
            app.swipeUp()
        }
        ingredient.tap()
        XCTAssertTrue(app.navigationBars["Ingredient"].waitForExistence(timeout: Self.timeout), "The ingredient did not open")

        let quantity = app.textFields.matching(NSPredicate(format: "placeholderValue == %@", "Quantity")).firstMatch
        quantity.tap()
        let done = app.keyboards.buttons.matching(NSPredicate(format: "label ==[c] %@", "done")).firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: Self.timeout), "The keyboard has no key that ends the input")
        record("Quantity keyboard")
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: Self.timeout), "The keyboard stays open")

        app.navigationBars["Ingredient"].buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Edit recipe"].waitForExistence(timeout: Self.timeout), "Done does not lead back to the recipe")
        record("Back in the recipe")
        app.buttons["Cancel"].tap()
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
