import Combine
import CoreData

/// Repository over Core Data for receipts. Exposes a Combine publisher that emits
/// the full, date-sorted list whenever the underlying store changes, so view
/// models can bind to it without knowing anything about Core Data.
protocol ReceiptStoring {
    /// Emits the current receipts immediately on subscribe, then on every change.
    var receiptsPublisher: AnyPublisher<[Receipt], Never> { get }
    func save(_ receipt: Receipt) throws
    func delete(id: UUID) throws
    func allReceipts() -> [Receipt]
}

final class ReceiptStore: NSObject, ReceiptStoring {
    private let context: NSManagedObjectContext
    private let imageStore: ImageStoring
    private let subject = CurrentValueSubject<[Receipt], Never>([])
    private let fetchedResultsController: NSFetchedResultsController<ReceiptEntity>

    init(context: NSManagedObjectContext, imageStore: ImageStoring = ImageStore()) {
        self.context = context
        self.imageStore = imageStore

        let request = ReceiptEntity.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "date", ascending: false),
            NSSortDescriptor(key: "createdAt", ascending: false)
        ]
        fetchedResultsController = NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        super.init()

        fetchedResultsController.delegate = self
        try? fetchedResultsController.performFetch()
        subject.send(currentReceipts())
    }

    var receiptsPublisher: AnyPublisher<[Receipt], Never> {
        subject.eraseToAnyPublisher()
    }

    func allReceipts() -> [Receipt] {
        currentReceipts()
    }

    func save(_ receipt: Receipt) throws {
        let entity = try existingEntity(id: receipt.id) ?? ReceiptEntity(context: context)
        apply(receipt, to: entity)
        try context.save()
    }

    func delete(id: UUID) throws {
        guard let entity = try existingEntity(id: id) else { return }
        // Capture the filename before the row is gone so we can clean up the
        // image on disk; otherwise it would be orphaned forever.
        let imageFilename = entity.imageFilename
        context.delete(entity)
        try context.save()
        if let imageFilename {
            imageStore.deleteImage(filename: imageFilename)
        }
    }

    // MARK: - Mapping

    private func existingEntity(id: UUID) throws -> ReceiptEntity? {
        let request = ReceiptEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        return try context.fetch(request).first
    }

    private func apply(_ receipt: Receipt, to entity: ReceiptEntity) {
        entity.id = receipt.id
        entity.merchant = receipt.merchant
        entity.date = receipt.date
        entity.total = NSDecimalNumber(decimal: receipt.total)
        entity.currencyCode = receipt.currencyCode
        entity.categoryRaw = receipt.category.rawValue
        entity.imageFilename = receipt.imageFilename
        entity.rawText = receipt.rawText
        entity.isCategoryUserSet = receipt.isCategoryUserSet
        entity.createdAt = receipt.createdAt
    }

    private func receipt(from entity: ReceiptEntity) -> Receipt {
        Receipt(
            id: entity.id,
            merchant: entity.merchant,
            date: entity.date,
            total: entity.total.decimalValue,
            currencyCode: entity.currencyCode,
            category: ExpenseCategory.from(rawValue: entity.categoryRaw),
            imageFilename: entity.imageFilename,
            rawText: entity.rawText,
            isCategoryUserSet: entity.isCategoryUserSet,
            createdAt: entity.createdAt
        )
    }

    private func currentReceipts() -> [Receipt] {
        (fetchedResultsController.fetchedObjects ?? []).map(receipt(from:))
    }
}

extension ReceiptStore: NSFetchedResultsControllerDelegate {
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        subject.send(currentReceipts())
    }
}
