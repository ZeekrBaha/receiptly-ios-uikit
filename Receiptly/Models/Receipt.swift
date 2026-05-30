import Foundation

/// Plain domain model used throughout the app. Kept free of Core Data / UIKit so
/// it is trivial to construct in tests and pass between layers. The Core Data
/// `ReceiptEntity` maps to and from this type (see `ReceiptStore`).
struct Receipt: Hashable, Identifiable {
    let id: UUID
    var merchant: String
    var date: Date
    var total: Decimal
    var currencyCode: String
    var category: ExpenseCategory
    var imageFilename: String?
    var rawText: String?
    /// True once the user has manually chosen the category (so auto-categorization
    /// won't silently overwrite their choice, and we can learn the override).
    var isCategoryUserSet: Bool
    let createdAt: Date

    init(
        id: UUID = UUID(),
        merchant: String,
        date: Date,
        total: Decimal,
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        category: ExpenseCategory,
        imageFilename: String? = nil,
        rawText: String? = nil,
        isCategoryUserSet: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.merchant = merchant
        self.date = date
        self.total = total
        self.currencyCode = currencyCode
        self.category = category
        self.imageFilename = imageFilename
        self.rawText = rawText
        self.isCategoryUserSet = isCategoryUserSet
        self.createdAt = createdAt
    }
}
