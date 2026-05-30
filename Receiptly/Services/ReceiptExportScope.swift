import Foundation

/// A user-selectable date range that narrows which receipts get exported to CSV.
/// Kept as a pure value type (no UIKit) so the filtering logic is unit-testable.
enum ReceiptExportScope: Equatable {
    /// Every receipt, regardless of date.
    case allTime
    /// The calendar month containing the given date.
    case month(of: Date)
    /// A full tax year: Jan 1 (inclusive) through the following Jan 1 (exclusive).
    case taxYear(Int)

    /// The half-open date interval this scope covers, or `nil` for `.allTime`.
    func dateInterval(calendar: Calendar = .current) -> DateInterval? {
        switch self {
        case .allTime:
            return nil
        case .month(let date):
            return calendar.dateInterval(of: .month, for: date)
        case .taxYear(let year):
            var startComponents = DateComponents()
            startComponents.year = year
            startComponents.month = 1
            startComponents.day = 1
            var endComponents = DateComponents()
            endComponents.year = year + 1
            endComponents.month = 1
            endComponents.day = 1
            guard let start = calendar.date(from: startComponents),
                  let end = calendar.date(from: endComponents) else {
                return nil
            }
            return DateInterval(start: start, end: end)
        }
    }

    /// Returns the receipts whose date falls within this scope. The interval is
    /// treated as half-open `[start, end)` so a receipt at exactly the next
    /// period's boundary isn't double-counted.
    func filter(_ receipts: [Receipt], calendar: Calendar = .current) -> [Receipt] {
        guard let interval = dateInterval(calendar: calendar) else { return receipts }
        return receipts.filter { $0.date >= interval.start && $0.date < interval.end }
    }
}
