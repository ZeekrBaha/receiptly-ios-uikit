import CoreData

/// Owns the Core Data stack. Use `.shared` in the app; use `init(inMemory: true)`
/// in unit tests to get a throwaway store with no disk footprint.
final class CoreDataStack {
    static let shared = CoreDataStack()

    /// The model is loaded exactly once and reused across every stack instance.
    /// Re-parsing the same `.momd` per container (as unit tests would, creating a
    /// fresh in-memory stack each time) registers duplicate entity descriptions
    /// against one managed-object subclass, which trips Core Data's
    /// "failed to find a unique match" error. One shared model avoids that.
    private static let managedObjectModel: NSManagedObjectModel = {
        let bundle = Bundle(for: ReceiptEntity.self)
        guard let url = bundle.url(forResource: "Receiptly", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            fatalError("Failed to locate the Receiptly Core Data model")
        }
        return model
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Receiptly", managedObjectModel: Self.managedObjectModel)

        if inMemory {
            // Writing to /dev/null keeps everything in memory and isolated per test.
            let description = NSPersistentStoreDescription()
            description.url = URL(fileURLWithPath: "/dev/null")
            container.persistentStoreDescriptions = [description]
        }

        container.loadPersistentStores { _, error in
            if let error {
                // A failure here means the model/store is misconfigured at build time —
                // fail loudly rather than limping along with a broken store.
                fatalError("Failed to load Core Data store: \(error)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    var viewContext: NSManagedObjectContext { container.viewContext }

    /// Background context for OCR/save work that should stay off the main thread.
    func newBackgroundContext() -> NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return context
    }
}
