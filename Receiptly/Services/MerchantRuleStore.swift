import CoreData

/// Core Data implementation of `MerchantRuleStoring`. Persists the user's learned
/// category overrides keyed by an uppercased merchant keyword.
final class MerchantRuleStore: MerchantRuleStoring {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func override(for upperText: String) -> ExpenseCategory? {
        // Rule set is tiny (one per re-categorized merchant), so an in-memory
        // substring scan is simpler and fast enough.
        let rules = (try? context.fetch(MerchantRuleEntity.fetchRequest())) ?? []
        for rule in rules where upperText.contains(rule.merchantKeyword.uppercased()) {
            return ExpenseCategory.from(rawValue: rule.categoryRaw)
        }
        return nil
    }

    func saveOverride(keyword: String, category: ExpenseCategory) {
        let upper = keyword.uppercased()
        let request = MerchantRuleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "merchantKeyword == %@", upper)
        request.fetchLimit = 1

        let entity = (try? context.fetch(request))?.first ?? MerchantRuleEntity(context: context)
        entity.merchantKeyword = upper
        entity.categoryRaw = category.rawValue
        try? context.save()
    }
}
