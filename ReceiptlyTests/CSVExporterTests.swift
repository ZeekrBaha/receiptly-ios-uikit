import XCTest
@testable import Receiptly

final class CSVExporterTests: XCTestCase {
    private let exporter = CSVExporter()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func makeReceipt(
        merchant: String = "Starbucks",
        total: Decimal = 5.40,
        category: ExpenseCategory = .meals,
        currency: String = "USD",
        on date: Date
    ) -> Receipt {
        Receipt(merchant: merchant, date: date, total: total, currencyCode: currency, category: category)
    }

    func testEmptyReceiptsProduceHeaderOnly() {
        XCTAssertEqual(exporter.makeCSV(from: []), "Date,Merchant,Category,Amount,Currency")
    }

    func testSingleReceiptProducesHeaderAndRow() {
        let csv = exporter.makeCSV(from: [makeReceipt(on: date(2024, 3, 5))])
        let lines = csv.components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[0], "Date,Merchant,Category,Amount,Currency")
        XCTAssertEqual(lines[1], "2024-03-05,Starbucks,Meals,5.40,USD")
    }

    func testAmountAlwaysHasTwoDecimalsAndNoGrouping() {
        let csv = exporter.makeCSV(from: [makeReceipt(total: 1250, on: date(2024, 1, 1))])
        XCTAssertTrue(csv.contains(",1250.00,"), "Expected ungrouped two-decimal amount, got: \(csv)")
    }

    func testMerchantContainingCommaIsQuoted() {
        let csv = exporter.makeCSV(from: [makeReceipt(merchant: "Joe's, Diner", on: date(2024, 1, 1))])
        XCTAssertTrue(csv.contains("\"Joe's, Diner\""), "Got: \(csv)")
    }

    func testMerchantContainingQuotesHasThemDoubled() {
        let csv = exporter.makeCSV(from: [makeReceipt(merchant: "Bob \"The\" Grill", on: date(2024, 1, 1))])
        XCTAssertTrue(csv.contains("\"Bob \"\"The\"\" Grill\""), "Got: \(csv)")
    }

    func testMultipleReceiptsEachGetARow() {
        let csv = exporter.makeCSV(from: [
            makeReceipt(merchant: "A", on: date(2024, 1, 1)),
            makeReceipt(merchant: "B", on: date(2024, 1, 2))
        ])
        XCTAssertEqual(csv.components(separatedBy: "\n").count, 3)
    }
}
