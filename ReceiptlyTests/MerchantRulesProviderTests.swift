import XCTest
@testable import Receiptly

final class MerchantRulesProviderTests: XCTestCase {
    func testShippedRulesFileDecodesToKnownMappings() {
        let rules = MerchantRulesProvider.loadBuiltInRules()
        XCTAssertFalse(rules.isEmpty, "merchant_rules.json should ship in the app bundle")
        XCTAssertEqual(rules.first(where: { $0.keyword == "STARBUCKS" })?.category, .meals)
        XCTAssertEqual(rules.first(where: { $0.keyword == "SHELL" })?.category, .fuel)
    }
}
