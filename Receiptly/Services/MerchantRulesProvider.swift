import Foundation

/// Loads the built-in merchant→category rules shipped in the app bundle.
enum MerchantRulesProvider {
    static func loadBuiltInRules(bundle: Bundle = Bundle(for: ReceiptEntity.self)) -> [MerchantRule] {
        guard let url = bundle.url(forResource: "merchant_rules", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rules = try? MerchantRule.decode(from: data) else {
            return []
        }
        return rules
    }
}
