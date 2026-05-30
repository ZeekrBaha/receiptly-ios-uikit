import XCTest
@testable import Receiptly

final class ScanReviewViewModelTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func makeViewModel(
        merchant: String? = "Starbucks",
        date: Date? = nil,
        total: Decimal? = Decimal(string: "5.40"),
        suggested: ExpenseCategory = .meals
    ) -> ScanReviewViewModel {
        ScanReviewViewModel(
            parsed: ParsedReceipt(merchant: merchant, date: date, total: total),
            suggestedCategory: suggested,
            currencyCode: "USD",
            imageFilename: "abc.jpg",
            rawText: "raw",
            id: UUID(),
            now: now
        )
    }

    func testDateFallsBackToNowWhenParserHasNoDate() {
        XCTAssertEqual(makeViewModel(date: nil).date, now)
    }

    func testUsesParsedDateWhenPresent() {
        let parsedDate = Date(timeIntervalSince1970: 1_600_000_000)
        XCTAssertEqual(makeViewModel(date: parsedDate).date, parsedDate)
    }

    func testInitialTotalComesFromParsedTotal() {
        XCTAssertEqual(makeViewModel(total: Decimal(string: "5.40")).total, Decimal(string: "5.40"))
    }

    func testCanSaveIsTrueWithMerchantAndPositiveTotal() {
        XCTAssertTrue(makeViewModel().canSave)
    }

    func testCanSaveIsFalseWhenTotalEmpty() {
        XCTAssertFalse(makeViewModel(total: nil).canSave)
    }

    func testCanSaveIsFalseWhenTotalIsZero() {
        let vm = makeViewModel()
        vm.totalText = "0"
        XCTAssertFalse(vm.canSave)
    }

    func testCanSaveIsFalseWhenMerchantBlank() {
        XCTAssertFalse(makeViewModel(merchant: "   ").canSave)
    }

    func testDidUserChangeCategoryReflectsEdits() {
        let vm = makeViewModel(suggested: .meals)
        XCTAssertFalse(vm.didUserChangeCategory)
        vm.category = .travel
        XCTAssertTrue(vm.didUserChangeCategory)
    }

    func testMakeReceiptMapsFieldsAndMarksUserCategoryWhenChanged() {
        let vm = makeViewModel(suggested: .meals)
        vm.merchant = "  Shell  "
        vm.totalText = "42.00"
        vm.category = .fuel

        let receipt = vm.makeReceipt()
        XCTAssertEqual(receipt.merchant, "Shell")
        XCTAssertEqual(receipt.total, Decimal(string: "42.00"))
        XCTAssertEqual(receipt.category, .fuel)
        XCTAssertEqual(receipt.currencyCode, "USD")
        XCTAssertEqual(receipt.imageFilename, "abc.jpg")
        XCTAssertTrue(receipt.isCategoryUserSet, "Changing category should flag it as user-set")
    }
}
