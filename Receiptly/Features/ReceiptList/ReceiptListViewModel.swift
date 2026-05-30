import Combine
import Foundation

/// Exposes the receipt list and running total to the list screen, bound to the
/// store's Combine publisher.
final class ReceiptListViewModel {
    @Published private(set) var receipts: [Receipt] = []

    /// Emits a user-facing message when an action (e.g. delete) fails, so the
    /// view can surface it instead of failing silently.
    let errorMessages = PassthroughSubject<String, Never>()

    private let store: ReceiptStoring
    private let calendar: Calendar
    /// Injected so "this month" is deterministic in tests.
    private let now: () -> Date

    init(store: ReceiptStoring, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.calendar = calendar
        self.now = now
        // Both the real store (main-context FRC) and the test fake emit on the
        // main thread, so bind directly — no scheduler hop needed.
        store.receiptsPublisher.assign(to: &$receipts)
    }

    /// Lifetime total across all currently-listed receipts.
    var total: Decimal {
        receipts.reduce(Decimal(0)) { $0 + $1.total }
    }

    /// Total of receipts dated within the current calendar month — the value the
    /// list's "Total this month" card shows.
    var monthlyTotal: Decimal {
        receipts
            .filter { calendar.isDate($0.date, equalTo: now(), toGranularity: .month) }
            .reduce(Decimal(0)) { $0 + $1.total }
    }

    func deleteReceipt(id: UUID) {
        do {
            try store.delete(id: id)
        } catch {
            errorMessages.send("Couldn't delete this receipt. Please try again.")
        }
    }
}
