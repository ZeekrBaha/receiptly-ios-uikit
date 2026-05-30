import Combine
import XCTest
@testable import Receiptly

final class ReceiptStoreTests: XCTestCase {
    private var stack: CoreDataStack!
    private var store: ReceiptStore!
    private var cancellables: Set<AnyCancellable>!

    override func setUp() {
        super.setUp()
        stack = CoreDataStack(inMemory: true)
        store = ReceiptStore(context: stack.viewContext)
        cancellables = []
    }

    override func tearDown() {
        cancellables = nil
        store = nil
        stack = nil
        super.tearDown()
    }

    private func makeReceipt(
        id: UUID = UUID(),
        merchant: String = "Starbucks",
        date: Date = Date(timeIntervalSince1970: 1_700_000_000),
        total: Decimal = 5.40,
        category: ExpenseCategory = .meals
    ) -> Receipt {
        Receipt(id: id, merchant: merchant, date: date, total: total, category: category)
    }

    func testSaveInsertsReceipt() throws {
        let receipt = makeReceipt()
        try store.save(receipt)

        let all = store.allReceipts()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.merchant, "Starbucks")
        XCTAssertEqual(all.first?.total, 5.40)
        XCTAssertEqual(all.first?.category, .meals)
    }

    func testSaveUpdatesExistingReceiptInPlace() throws {
        let id = UUID()
        try store.save(makeReceipt(id: id, merchant: "Starbucks"))
        try store.save(makeReceipt(id: id, merchant: "Starbucks Reserve", category: .meals))

        let all = store.allReceipts()
        XCTAssertEqual(all.count, 1, "Saving with the same id should update, not duplicate")
        XCTAssertEqual(all.first?.merchant, "Starbucks Reserve")
    }

    func testDeleteRemovesReceipt() throws {
        let receipt = makeReceipt()
        try store.save(receipt)
        try store.delete(id: receipt.id)

        XCTAssertTrue(store.allReceipts().isEmpty)
    }

    func testReceiptsAreSortedByDateDescending() throws {
        let older = makeReceipt(merchant: "Older", date: Date(timeIntervalSince1970: 1_000))
        let newer = makeReceipt(merchant: "Newer", date: Date(timeIntervalSince1970: 2_000))
        try store.save(older)
        try store.save(newer)

        let all = store.allReceipts()
        XCTAssertEqual(all.map(\.merchant), ["Newer", "Older"])
    }

    func testPublisherEmitsAfterSave() throws {
        let expectation = expectation(description: "publisher emits saved receipt")
        var received: [Receipt] = []

        store.receiptsPublisher
            .dropFirst() // ignore the initial empty emission
            .sink { receipts in
                received = receipts
                if !receipts.isEmpty { expectation.fulfill() }
            }
            .store(in: &cancellables)

        try store.save(makeReceipt(merchant: "Shell"))

        wait(for: [expectation], timeout: 2.0)
        XCTAssertEqual(received.count, 1)
        XCTAssertEqual(received.first?.merchant, "Shell")
    }
}
