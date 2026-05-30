import XCTest
@testable import Receiptly

final class ReceiptParserTests: XCTestCase {
    private let parser = ReceiptParser()

    // MARK: - Total

    func testExtractsTotalFromTotalLine() {
        let parsed = parser.parse(lines: ["STARBUCKS", "Latte 5.40", "TOTAL 5.40"])
        XCTAssertEqual(parsed.total, Decimal(string: "5.40"))
    }

    func testPrefersGrandTotalOverSubtotal() {
        let parsed = parser.parse(lines: ["SUBTOTAL 10.00", "TAX 0.80", "TOTAL 10.80"])
        XCTAssertEqual(parsed.total, Decimal(string: "10.80"))
    }

    func testFallsBackToLargestAmountWhenNoTotalKeyword() {
        let parsed = parser.parse(lines: ["Item A 3.00", "Item B 12.50", "Item C 1.25"])
        XCTAssertEqual(parsed.total, Decimal(string: "12.50"))
    }

    func testParsesAmountWithThousandsSeparator() {
        let parsed = parser.parse(lines: ["TOTAL 1,250.00"])
        XCTAssertEqual(parsed.total, Decimal(string: "1250.00"))
    }

    func testReturnsNilTotalWhenNoAmounts() {
        let parsed = parser.parse(lines: ["THANK YOU", "COME AGAIN"])
        XCTAssertNil(parsed.total)
    }

    func testParsesCurrencySymbolPrefixedAmounts() {
        XCTAssertEqual(parser.parse(lines: ["TOTAL $5.40"]).total, Decimal(string: "5.40"))
        XCTAssertEqual(parser.parse(lines: ["TOTAL £12.99"]).total, Decimal(string: "12.99"))
    }

    func testParsesEuropeanCommaDecimal() {
        XCTAssertEqual(parser.parse(lines: ["TOTAL 3,50"]).total, Decimal(string: "3.50"))
    }

    func testParsesEuropeanThousandsAndCommaDecimal() {
        // 1.250,00 → one thousand two hundred fifty.
        XCTAssertEqual(parser.parse(lines: ["TOTAL 1.250,00"]).total, Decimal(string: "1250.00"))
    }

    func testParsesNegativeRefundTotal() {
        XCTAssertEqual(parser.parse(lines: ["REFUND", "TOTAL -5.40"]).total, Decimal(string: "-5.40"))
    }

    func testAmountPaidLineCountsAsTotal() {
        let parsed = parser.parse(lines: ["SUBTOTAL 10.00", "TAX 1.50", "AMOUNT PAID 11.50"])
        XCTAssertEqual(parsed.total, Decimal(string: "11.50"))
    }

    func testCashAndChangeLinesIgnoredInFallback() {
        // No explicit total line: the $20 cash tendered and $15.50 change must not
        // beat the actual item total.
        let parsed = parser.parse(lines: ["Espresso 4.50", "CASH 20.00", "CHANGE 15.50"])
        XCTAssertEqual(parsed.total, Decimal(string: "4.50"))
    }

    func testMultiPagePicksGrandTotalAcrossPages() {
        let parsed = parser.parse(lines: [
            "STORE — PAGE 1", "Item 12.00", "SUBTOTAL 12.00",
            "STORE — PAGE 2", "TAX 1.00", "TOTAL 13.00"
        ])
        XCTAssertEqual(parsed.total, Decimal(string: "13.00"))
    }

    // MARK: - Merchant

    func testMerchantIsFirstLineContainingLetters() {
        let parsed = parser.parse(lines: ["", "   ", "123456", "WALMART", "TOTAL 9.99"])
        XCTAssertEqual(parsed.merchant, "WALMART")
    }

    func testMerchantIsTrimmed() {
        let parsed = parser.parse(lines: ["   Trader Joe's   ", "TOTAL 4.00"])
        XCTAssertEqual(parsed.merchant, "Trader Joe's")
    }

    func testReturnsNilMerchantWhenNoLetters() {
        let parsed = parser.parse(lines: ["", "12345", "$$$"])
        XCTAssertNil(parsed.merchant)
    }

    // MARK: - Date

    func testExtractsSlashDate() {
        let parsed = parser.parse(lines: ["STORE", "12/25/2023", "TOTAL 5.00"])
        assertDate(parsed.date, year: 2023, month: 12, day: 25)
    }

    func testExtractsWrittenDate() {
        let parsed = parser.parse(lines: ["STORE", "Jan 5, 2024", "TOTAL 5.00"])
        assertDate(parsed.date, year: 2024, month: 1, day: 5)
    }

    func testReturnsNilDateWhenNonePresent() {
        let parsed = parser.parse(lines: ["STORE", "TOTAL 5.00"])
        XCTAssertNil(parsed.date)
    }

    // MARK: - Empty input

    func testEmptyLinesProduceEmptyResult() {
        let parsed = parser.parse(lines: [])
        XCTAssertNil(parsed.merchant)
        XCTAssertNil(parsed.date)
        XCTAssertNil(parsed.total)
    }

    // MARK: - Helpers

    private func assertDate(
        _ date: Date?,
        year: Int,
        month: Int,
        day: Int,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let date else {
            XCTFail("Expected a date but got nil", file: file, line: line)
            return
        }
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        XCTAssertEqual(components.year, year, file: file, line: line)
        XCTAssertEqual(components.month, month, file: file, line: line)
        XCTAssertEqual(components.day, day, file: file, line: line)
    }
}
