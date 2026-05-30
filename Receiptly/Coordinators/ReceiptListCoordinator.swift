import UIKit

/// Drives the main flow: the receipt list, editing a receipt, exporting CSV, and
/// kicking off the scan flow to add a receipt.
final class ReceiptListCoordinator: Coordinator {
    let navigationController: UINavigationController
    var childCoordinators: [Coordinator] = []

    private let dependencies: AppDependencies

    init(navigationController: UINavigationController, dependencies: AppDependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() {
        let viewModel = ReceiptListViewModel(store: dependencies.receiptStore)
        let listVC = ReceiptListViewController(viewModel: viewModel, currencyCode: dependencies.currencyCode)
        listVC.onAdd = { [weak self] in self?.startScanFlow() }
        listVC.onExport = { [weak self] in self?.exportCSV() }
        listVC.onSelect = { [weak self] receipt in self?.showEdit(receipt) }
        navigationController.setViewControllers([listVC], animated: false)
    }

    // MARK: - Add

    private func startScanFlow() {
        let flow = ScanFlow(navigationController: navigationController, dependencies: dependencies)
        flow.onFinish = { [weak self, weak flow] in
            self?.childCoordinators.removeAll { $0 === flow }
        }
        childCoordinators.append(flow)
        flow.start()
    }

    // MARK: - Edit

    private func showEdit(_ receipt: Receipt) {
        let viewModel = ScanReviewViewModel(
            parsed: ParsedReceipt(merchant: receipt.merchant, date: receipt.date, total: receipt.total),
            suggestedCategory: receipt.category,
            currencyCode: receipt.currencyCode,
            imageFilename: receipt.imageFilename,
            rawText: receipt.rawText,
            id: receipt.id
        )
        let editVC = ScanReviewViewController(viewModel: viewModel)
        editVC.onSave = { [weak self] updated, categoryChanged in
            self?.persist(updated, categoryChanged: categoryChanged)
            self?.navigationController.popViewController(animated: true)
        }
        editVC.onDelete = { [weak self] toDelete in
            try? self?.dependencies.receiptStore.delete(id: toDelete.id)
            self?.navigationController.popViewController(animated: true)
        }
        navigationController.pushViewController(editVC, animated: true)
    }

    // MARK: - Export

    private func exportCSV() {
        let receipts = dependencies.receiptStore.allReceipts()
        let csv = dependencies.csvExporter.makeCSV(from: receipts)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("receipts.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            return
        }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        navigationController.present(activity, animated: true)
    }

    private func persist(_ receipt: Receipt, categoryChanged: Bool) {
        try? dependencies.receiptStore.save(receipt)
        if categoryChanged {
            dependencies.categorization.learn(keyword: receipt.merchant, category: receipt.category)
        }
    }
}
