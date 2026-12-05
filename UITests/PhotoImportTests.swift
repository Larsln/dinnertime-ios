import XCTest

/// Queues an import of photos from the library, against a real server.
///
/// The first three photos the picker lists should show recipes; the test is skipped where the library holds fewer.
@MainActor
final class PhotoImportTests: XCTestCase {
    private static let timeout: TimeInterval = 20

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testPhotosOfTheLibraryBecomeAnImport() throws {
        try TestAccount.fromEnvironment().signInIfNeeded(to: app)
        app.buttons["Import"].firstMatch.tap()
        let fromPhotos = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From photos'")).firstMatch
        XCTAssertTrue(fromPhotos.waitForExistence(timeout: Self.timeout))
        fromPhotos.tap()
        XCTAssertFalse(app.buttons["Import"].firstMatch.isEnabled)
        app.buttons["Choose from library"].tap()

        let photos = app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo, '"))
        guard photos.element(boundBy: 2).waitForExistence(timeout: Self.timeout * 4) else {
            throw XCTSkip("The library holds fewer than three photos.")
        }
        record("Library")
        for index in 0..<3 {
            photos.element(boundBy: index).tap()
        }
        app.buttons["Add"].firstMatch.tap()

        let removals = app.buttons.matching(identifier: "Remove photo")
        XCTAssertTrue(removals.element(boundBy: 2).waitForExistence(timeout: Self.timeout), "Not all three photos were taken over")
        app.buttons.matching(identifier: "Move back").firstMatch.tap()
        app.buttons.matching(identifier: "Move forward").element(boundBy: 1).tap()
        XCTAssertEqual(removals.count, 3)
        record("Pages")
        app.navigationBars["Recipes from photos"].buttons["Import"].tap()

        XCTAssertTrue(app.staticTexts["3 photos"].waitForExistence(timeout: Self.timeout))
        record("Queued")
    }

    private func record(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
