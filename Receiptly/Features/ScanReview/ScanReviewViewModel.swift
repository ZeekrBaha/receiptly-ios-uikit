import Combine
import Foundation

/// Drives the review screen shown after OCR. Holds editable, validated fields and
/// produces a `Receipt` to save. UIKit-free so it is fully unit-testable.
final class ScanReviewViewModel {
    @Published var merchant: String
    @Published var date: Date
    @Published var totalText: String
    @Published var category: ExpenseCategory

    let currencyCode: String
    private let imageFilename: String?
    private let rawText: String?
    private let suggestedCategory: ExpenseCategory
    private let receiptID: UUID

    init(
        parsed: ParsedReceipt,
        suggestedCategory: ExpenseCategory,
        currencyCode: String,
        imageFilename: String?,
        rawText: String?,
        id: UUID = UUID(),
        now: Date = Date()
    ) {
        self.currencyCode = currencyCode
        self.imageFilename = imageFilename
        self.rawText = rawText
        self.suggestedCategory = suggestedCategory
        self.receiptID = id

        self.merchant = parsed.merchant ?? ""
        self.date = parsed.date ?? now
        self.totalText = parsed.total.map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
        self.category = suggestedCategory
    }

    /// The entered amount, or nil if blank/invalid.
    var total: Decimal? {
        let trimmed = totalText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let value = Decimal(string: trimmed) else { return nil }
        return value
    }

    /// Saveable once there's a positive amount and a non-blank merchant.
    var canSave: Bool {
        guard let total, total > 0 else { return false }
        return !merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var didUserChangeCategory: Bool { category != suggestedCategory }

    func makeReceipt() -> Receipt {
        Receipt(
            id: receiptID,
            merchant: merchant.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date,
            total: total ?? 0,
            currencyCode: currencyCode,
            category: category,
            imageFilename: imageFilename,
            rawText: rawText,
            isCategoryUserSet: didUserChangeCategory
        )
    }
}
