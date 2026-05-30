import XCTest
@testable import Receiptly

final class CategorizationServiceTests: XCTestCase {

    /// In-memory fake so categorization logic is tested without Core Data.
    private final class FakeOverrideStore: MerchantRuleStoring {
        var overrides: [(keyword: String, category: ExpenseCategory)] = []
        private(set) var saved: [(keyword: String, category: ExpenseCategory)] = []

        func override(for upperText: String) -> ExpenseCategory? {
            for entry in overrides where upperText.contains(entry.keyword.uppercased()) {
                return entry.category
            }
            return nil
        }

        func saveOverride(keyword: String, category: ExpenseCategory) {
            saved.append((keyword, category))
            overrides.append((keyword, category))
        }
    }

    private func makeService(
        rules: [MerchantRule],
        store: MerchantRuleStoring = FakeOverrideStore()
    ) -> CategorizationService {
        CategorizationService(builtInRules: rules, overrideStore: store)
    }

    func testMatchesBuiltInRuleBySubstring() {
        let service = makeService(rules: [MerchantRule(keyword: "STARBUCKS", category: .meals)])
        XCTAssertEqual(service.category(for: "STARBUCKS #4471"), .meals)
    }

    func testMatchingIsCaseInsensitive() {
        let service = makeService(rules: [MerchantRule(keyword: "Shell", category: .fuel)])
        XCTAssertEqual(service.category(for: "shell gas station"), .fuel)
    }

    func testReturnsOtherWhenNoRuleMatches() {
        let service = makeService(rules: [MerchantRule(keyword: "STARBUCKS", category: .meals)])
        XCTAssertEqual(service.category(for: "Local Bodega"), .other)
    }

    func testLearnedOverrideTakesPrecedenceOverBuiltIn() {
        let store = FakeOverrideStore()
        store.overrides = [("STARBUCKS", .entertainment)]
        let service = makeService(
            rules: [MerchantRule(keyword: "STARBUCKS", category: .meals)],
            store: store
        )
        XCTAssertEqual(service.category(for: "STARBUCKS Downtown"), .entertainment)
    }

    func testLearnSavesOverrideToStore() {
        let store = FakeOverrideStore()
        let service = makeService(rules: [], store: store)
        service.learn(keyword: "WALMART", category: .groceries)
        XCTAssertEqual(store.saved.count, 1)
        XCTAssertEqual(store.saved.first?.keyword, "WALMART")
        XCTAssertEqual(store.saved.first?.category, .groceries)
    }

    func testDecodesBuiltInRulesFromJSONAndDropsUnknownCategories() throws {
        let json = Data("""
        { "STARBUCKS": "meals", "SHELL": "fuel", "MYSTERY": "not_a_category" }
        """.utf8)
        let rules = try MerchantRule.decode(from: json)
        XCTAssertTrue(rules.contains(MerchantRule(keyword: "STARBUCKS", category: .meals)))
        XCTAssertTrue(rules.contains(MerchantRule(keyword: "SHELL", category: .fuel)))
        XCTAssertFalse(rules.contains(where: { $0.keyword == "MYSTERY" }))
    }
}
