import CoreData

/// Manual NSManagedObject subclass for `MerchantRuleEntity`. Stores user-learned
/// overrides: when a user re-categorizes a receipt, we remember that merchant's
/// keyword -> category choice so future scans default to it.
@objc(MerchantRuleEntity)
final class MerchantRuleEntity: NSManagedObject {
    @nonobjc class func fetchRequest() -> NSFetchRequest<MerchantRuleEntity> {
        NSFetchRequest<MerchantRuleEntity>(entityName: "MerchantRuleEntity")
    }

    @NSManaged var merchantKeyword: String
    @NSManaged var categoryRaw: String
}
