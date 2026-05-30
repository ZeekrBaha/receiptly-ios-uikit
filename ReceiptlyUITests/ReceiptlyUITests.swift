import XCTest

/// End-to-end UI tests for the core flows. Each test launches the app in a
/// deterministic state via launch arguments (`-uiTestReset` for an empty store,
/// `-seedDemoData` for the four demo receipts).
final class ReceiptlyUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    /// Polls until an element no longer exists (XCTest only has a built-in wait
    /// for appearance).
    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval = 3) {
        let deadline = Date(timeIntervalSinceNow: timeout)
        while element.exists && Date() < deadline {
            usleep(100_000)
        }
        XCTAssertFalse(element.exists, "Element still present after \(timeout)s")
    }

    // MARK: - Empty state

    func testEmptyStateShowsScanAndManualEntryButNoExport() {
        let app = launch(["-uiTestReset"])

        XCTAssertTrue(app.staticTexts["No receipts yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["scanReceiptButton"].exists)
        XCTAssertTrue(app.buttons["enterManuallyButton"].exists)
        // The export control is hidden when there are no receipts.
        XCTAssertFalse(app.buttons["exportButton"].exists)
    }

    // MARK: - List

    func testSeededListShowsReceiptsAndExportButton() {
        let app = launch(["-seedDemoData"])

        XCTAssertTrue(app.staticTexts["Shell"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Costco"].exists)
        XCTAssertTrue(app.buttons["exportButton"].exists)
    }

    // MARK: - Form validation

    func testManualEntrySaveIsDisabledUntilMerchantAndAmountEntered() {
        let app = launch(["-uiTestReset"])

        app.buttons["enterManuallyButton"].tap()

        let saveButton = app.buttons["saveButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        XCTAssertFalse(saveButton.isEnabled, "Save should be disabled with empty fields")

        app.textFields["merchantField"].tap()
        app.textFields["merchantField"].typeText("Corner Cafe")
        app.textFields["amountField"].tap()
        app.textFields["amountField"].typeText("12.34")

        XCTAssertTrue(saveButton.isEnabled, "Save should enable once merchant + amount are valid")
    }

    // MARK: - Delete

    func testSwipeToDeleteRemovesReceipt() {
        let app = launch(["-seedDemoData"])

        let shell = app.staticTexts["Shell"]
        XCTAssertTrue(shell.waitForExistence(timeout: 5))

        shell.swipeLeft()
        app.buttons["Delete"].tap()

        waitForDisappearance(of: shell)
    }

    // MARK: - Export

    func testExportPresentsScopeOptions() {
        let app = launch(["-seedDemoData"])

        XCTAssertTrue(app.staticTexts["Shell"].waitForExistence(timeout: 5))
        app.buttons["exportButton"].tap()

        XCTAssertTrue(app.buttons["All receipts"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["This month"].exists)
        XCTAssertTrue(app.buttons["Tax year 2026"].exists)
        // The sheet is dismissed automatically when the app is terminated in
        // teardown; no need to tap Cancel (its hit target is unreliable in CI).
    }
}
