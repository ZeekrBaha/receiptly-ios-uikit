import Foundation

/// A built-in merchant keyword → category mapping (loaded from merchant_rules.json).
struct MerchantRule: Equatable {
    let keyword: String
    let category: ExpenseCategory

    /// Decodes a `{ "KEYWORD": "categoryRawValue" }` JSON blob, dropping any entry
    /// whose category isn't a known `ExpenseCategory`.
    static func decode(from data: Data) throws -> [MerchantRule] {
        let raw = try JSONDecoder().decode([String: String].self, from: data)
        return raw.compactMap { keyword, categoryRaw in
            guard let category = ExpenseCategory(rawValue: categoryRaw) else { return nil }
            return MerchantRule(keyword: keyword, category: category)
        }
    }
}

/// Storage for user-learned category overrides. Implemented by Core Data in the
/// app and by a fake in tests.
protocol MerchantRuleStoring {
    /// `upperText` is already uppercased by the caller; returns a learned category
    /// if any stored keyword is contained in it.
    func override(for upperText: String) -> ExpenseCategory?
    func saveOverride(keyword: String, category: ExpenseCategory)
}

/// Decides a receipt's category from on-device rules: learned overrides win,
/// then built-in keyword rules, else `.other`. No network, no API.
struct CategorizationService {
    let builtInRules: [MerchantRule]
    let overrideStore: MerchantRuleStoring

    func category(for text: String) -> ExpenseCategory {
        let upper = text.uppercased()
        if let learned = overrideStore.override(for: upper) {
            return learned
        }
        for rule in builtInRules where upper.contains(rule.keyword.uppercased()) {
            return rule.category
        }
        return .other
    }

    func learn(keyword: String, category: ExpenseCategory) {
        overrideStore.saveOverride(keyword: keyword, category: category)
    }
}
