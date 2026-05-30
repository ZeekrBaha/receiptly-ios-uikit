import CoreData

/// Manual NSManagedObject subclass for the `ReceiptEntity` in the model.
/// Codegen is set to manual in the .xcdatamodel so these are the only definitions.
@objc(ReceiptEntity)
final class ReceiptEntity: NSManagedObject {
    @nonobjc class func fetchRequest() -> NSFetchRequest<ReceiptEntity> {
        NSFetchRequest<ReceiptEntity>(entityName: "ReceiptEntity")
    }

    @NSManaged var id: UUID
    @NSManaged var merchant: String
    @NSManaged var date: Date
    @NSManaged var total: NSDecimalNumber
    @NSManaged var currencyCode: String
    @NSManaged var categoryRaw: String
    @NSManaged var imageFilename: String?
    @NSManaged var rawText: String?
    @NSManaged var isCategoryUserSet: Bool
    @NSManaged var createdAt: Date
}
