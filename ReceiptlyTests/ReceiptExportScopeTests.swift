import XCTest
@testable import Receiptly

final class ReceiptExportScopeTests: XCTestCase {

    /// UTC Gregorian calendar so date math is deterministic across machines.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return calendar.date(from: components)!
    }

    private func receipt(_ merchant: String, on date: Date) -> Receipt {
        Receipt(merchant: merchant, date: date, total: 1, category: .other)
    }

    private func sample() -> [Receipt] {
        [
            receipt("Jan2025", on: date(2025, 1, 15)),
            receipt("Dec2025", on: date(2025, 12, 31)),
            receipt("Jan2026", on: date(2026, 1, 1)),
            receipt("May2026", on: date(2026, 5, 10)),
            receipt("May2026b", on: date(2026, 5, 28))
        ]
    }

    func testAllTimeReturnsEverything() {
        let receipts = sample()
        XCTAssertEqual(ReceiptExportScope.allTime.filter(receipts, calendar: calendar).count, receipts.count)
    }

    func testTaxYearIncludesOnlyThatYear() {
        let names = ReceiptExportScope.taxYear(2025)
            .filter(sample(), calendar: calendar)
            .map(\.merchant)
        XCTAssertEqual(names, ["Jan2025", "Dec2025"])
    }

    func testTaxYearBoundaryIsHalfOpen() {
        // Jan 1 2026 belongs to tax year 2026, not 2025.
        let names2026 = ReceiptExportScope.taxYear(2026)
            .filter(sample(), calendar: calendar)
            .map(\.merchant)
        XCTAssertTrue(names2026.contains("Jan2026"))
        XCTAssertFalse(names2026.contains("Dec2025"))
    }

    func testMonthScopesToCalendarMonth() {
        let names = ReceiptExportScope.month(of: date(2026, 5, 1))
            .filter(sample(), calendar: calendar)
            .map(\.merchant)
        XCTAssertEqual(names, ["May2026", "May2026b"])
    }
}
