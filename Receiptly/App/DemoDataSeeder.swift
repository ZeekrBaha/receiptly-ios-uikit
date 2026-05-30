import Foundation

/// Seeds a fixed set of demo receipts for screenshots/QA.
/// Only runs when the app is launched with the `-seedDemoData` argument, so it
/// never affects normal use. Idempotent: it clears existing receipts first.
enum DemoDataSeeder {
    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-seedDemoData")
    }

    /// When true, the app presents the add/review form on launch (for screenshots).
    static var shouldShowAddForm: Bool {
        ProcessInfo.processInfo.arguments.contains("-showAddForm")
    }

    /// When true, the app presents the export scope sheet on launch (for screenshots).
    static var shouldShowExportOptions: Bool {
        ProcessInfo.processInfo.arguments.contains("-showExportOptions")
    }

    /// When true, clears all receipts on launch so UI tests get a clean empty state.
    static var shouldReset: Bool {
        ProcessInfo.processInfo.arguments.contains("-uiTestReset")
    }

    /// Removes every receipt without seeding new ones.
    static func reset(_ store: ReceiptStoring) {
        for existing in store.allReceipts() {
            try? store.delete(id: existing.id)
        }
    }

    static func seed(into store: ReceiptStoring) {
        // Clear any existing data so the demo state is deterministic.
        for existing in store.allReceipts() {
            try? store.delete(id: existing.id)
        }

        for receipt in demoReceipts() {
            try? store.save(receipt)
        }
    }

    private static func demoReceipts() -> [Receipt] {
        [
            make(merchant: "Shell", category: .fuel, total: 52.40, day: 27),
            make(merchant: "Blue Bottle", category: .meals, total: 8.75, day: 26),
            make(merchant: "Staples", category: .office, total: 31.02, day: 24),
            make(merchant: "Costco", category: .groceries, total: 192.00, day: 22)
        ]
    }

    private static func make(merchant: String, category: ExpenseCategory, total: Decimal, day: Int) -> Receipt {
        Receipt(
            merchant: merchant,
            date: dateInCurrentMonth(day: day),
            total: total,
            currencyCode: "USD",
            category: category
        )
    }

    /// Builds a date on the given day of the current month, so the "Total this
    /// month" card always includes the demo receipts.
    private static func dateInCurrentMonth(day: Int) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month], from: Date())
        components.day = day
        components.hour = 12
        return calendar.date(from: components) ?? Date()
    }
}
