import Combine
import Foundation

/// Exposes the receipt list and running total to the list screen, bound to the
/// store's Combine publisher.
final class ReceiptListViewModel {
    @Published private(set) var receipts: [Receipt] = []

    private let store: ReceiptStoring

    init(store: ReceiptStoring) {
        self.store = store
        // Both the real store (main-context FRC) and the test fake emit on the
        // main thread, so bind directly — no scheduler hop needed.
        store.receiptsPublisher.assign(to: &$receipts)
    }

    /// Running total across all currently-listed receipts.
    var total: Decimal {
        receipts.reduce(Decimal(0)) { $0 + $1.total }
    }

    func deleteReceipt(id: UUID) {
        try? store.delete(id: id)
    }
}
