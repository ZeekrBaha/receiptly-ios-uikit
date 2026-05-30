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
