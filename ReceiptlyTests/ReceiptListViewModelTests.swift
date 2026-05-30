import Combine
import XCTest
@testable import Receiptly

final class ReceiptListViewModelTests: XCTestCase {

    private struct StoreError: Error {}

    private final class FakeReceiptStore: ReceiptStoring {
        let subject = CurrentValueSubject<[Receipt], Never>([])
        private(set) var deletedIDs: [UUID] = []
        /// When true, `delete` throws so the error path can be exercised.
        var deleteShouldThrow = false

        var receiptsPublisher: AnyPublisher<[Receipt], Never> { subject.eraseToAnyPublisher() }
        func save(_ receipt: Receipt) throws {}
        func delete(id: UUID) throws {
            if deleteShouldThrow { throw StoreError() }
            deletedIDs.append(id)
        }
        func allReceipts() -> [Receipt] { subject.value }
    }

    private func receipt(_ merchant: String, _ total: Decimal, date: Date = Date()) -> Receipt {
        Receipt(merchant: merchant, date: date, total: total, category: .other)
    }

    /// A fixed reference instant ("now") and a UTC calendar so "this month" is
    /// deterministic regardless of when/where the tests run.
    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return utcCalendar.date(from: components)!
    }

    func testReceiptsReflectStoreEmissions() {
        let store = FakeReceiptStore()
        let viewModel = ReceiptListViewModel(store: store)

        store.subject.send([receipt("A", 1), receipt("B", 2)])

        XCTAssertEqual(viewModel.receipts.map(\.merchant), ["A", "B"])
    }

    func testTotalSumsAllReceiptTotals() {
        let store = FakeReceiptStore()
        let viewModel = ReceiptListViewModel(store: store)

        store.subject.send([receipt("A", Decimal(string: "3.50")!), receipt("B", Decimal(string: "6.50")!)])

        XCTAssertEqual(viewModel.total, Decimal(string: "10.00"))
    }

    func testMonthlyTotalIncludesOnlyCurrentMonthReceipts() {
        let store = FakeReceiptStore()
        let referenceNow = date(year: 2026, month: 5, day: 29)
        let viewModel = ReceiptListViewModel(store: store, calendar: utcCalendar, now: { referenceNow })

        store.subject.send([
            receipt("ThisMonthA", Decimal(string: "10.00")!, date: date(year: 2026, month: 5, day: 1)),
            receipt("ThisMonthB", Decimal(string: "5.50")!, date: date(year: 2026, month: 5, day: 28)),
            receipt("LastMonth", Decimal(string: "99.00")!, date: date(year: 2026, month: 4, day: 30)),
            receipt("LastYearSameMonth", Decimal(string: "7.00")!, date: date(year: 2025, month: 5, day: 15))
        ])

        XCTAssertEqual(viewModel.monthlyTotal, Decimal(string: "15.50"))
        // Lifetime total still sums everything.
        XCTAssertEqual(viewModel.total, Decimal(string: "121.50"))
    }

    func testMonthlyTotalIsZeroWhenNoReceiptsInCurrentMonth() {
        let store = FakeReceiptStore()
        let referenceNow = date(year: 2026, month: 5, day: 29)
        let viewModel = ReceiptListViewModel(store: store, calendar: utcCalendar, now: { referenceNow })

        store.subject.send([
            receipt("LastMonth", Decimal(string: "42.00")!, date: date(year: 2026, month: 4, day: 30))
        ])

        XCTAssertEqual(viewModel.monthlyTotal, Decimal(0))
    }

    func testDeleteForwardsToStore() {
        let store = FakeReceiptStore()
        let viewModel = ReceiptListViewModel(store: store)
        let id = UUID()

        viewModel.deleteReceipt(id: id)

        XCTAssertEqual(store.deletedIDs, [id])
    }

    func testDeleteFailureEmitsErrorMessage() {
        let store = FakeReceiptStore()
        store.deleteShouldThrow = true
        let viewModel = ReceiptListViewModel(store: store)

        var received: String?
        let cancellable = viewModel.errorMessages.sink { received = $0 }
        defer { cancellable.cancel() }

        viewModel.deleteReceipt(id: UUID())

        XCTAssertNotNil(received)
    }
}
