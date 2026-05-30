import CoreData
import XCTest
@testable import Receiptly

final class MerchantRuleStoreTests: XCTestCase {
    private var stack: CoreDataStack!
    private var store: MerchantRuleStore!

    override func setUp() {
        super.setUp()
        stack = CoreDataStack(inMemory: true)
        store = MerchantRuleStore(context: stack.viewContext)
    }

    override func tearDown() {
        store = nil
        stack = nil
        super.tearDown()
    }

    func testSavesAndMatchesOverrideBySubstring() {
        store.saveOverride(keyword: "Walmart", category: .groceries)
        XCTAssertEqual(store.override(for: "WALMART SUPERCENTER #123"), .groceries)
    }

    func testReturnsNilWhenNoOverrideMatches() {
        store.saveOverride(keyword: "Walmart", category: .groceries)
        XCTAssertNil(store.override(for: "TARGET STORE"))
    }

    func testSaveOverrideUpsertsTheSameKeyword() {
        store.saveOverride(keyword: "Walmart", category: .groceries)
        store.saveOverride(keyword: "Walmart", category: .office)

        XCTAssertEqual(store.override(for: "WALMART"), .office)

        let countRequest = NSFetchRequest<NSFetchRequestResult>(entityName: "MerchantRuleEntity")
        let count = try? stack.viewContext.count(for: countRequest)
        XCTAssertEqual(count, 1, "Re-saving the same keyword should update, not duplicate")
    }
}
