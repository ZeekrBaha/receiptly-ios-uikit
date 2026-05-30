import Combine
import XCTest
@testable import Receiptly

final class ReceiptListViewModelTests: XCTestCase {

    private final class FakeReceiptStore: ReceiptStoring {
        let subject = CurrentValueSubject<[Receipt], Never>([])
        private(set) var deletedIDs: [UUID] = []

        var receiptsPublisher: AnyPublisher<[Receipt], Never> { subject.eraseToAnyPublisher() }
        func save(_ receipt: Receipt) throws {}
        func delete(id: UUID) throws { deletedIDs.append(id) }
        func allReceipts() -> [Receipt] { subject.value }
    }

    private func receipt(_ merchant: String, _ total: Decimal) -> Receipt {
        Receipt(merchant: merchant, date: Date(), total: total, category: .other)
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

    func testDeleteForwardsToStore() {
        let store = FakeReceiptStore()
        let viewModel = ReceiptListViewModel(store: store)
        let id = UUID()

        viewModel.deleteReceipt(id: id)

        XCTAssertEqual(store.deletedIDs, [id])
    }
}
