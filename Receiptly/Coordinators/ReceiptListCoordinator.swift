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
        listVC.onScan = { [weak self] in self?.startScanFlow(directTo: .scan) }
        listVC.onManualEntry = { [weak self] in self?.startScanFlow(directTo: .manualEntry) }
        listVC.onExport = { [weak self] sender in self?.exportCSV(from: sender) }
        listVC.onSelect = { [weak self] receipt in self?.showEdit(receipt) }
        navigationController.setViewControllers([listVC], animated: false)

        if DemoDataSeeder.shouldShowExportOptions {
            // Present the real export sheet once the list (and its export button)
            // is on screen — used only for `-showExportOptions` screenshots/QA.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self, weak listVC] in
                guard let self, let sender = listVC?.navigationItem.rightBarButtonItem else { return }
                self.exportCSV(from: sender)
            }
        }
    }

    // MARK: - Add

    /// How to begin the add flow. The floating "+" button shows all options;
    /// the empty state's buttons jump straight to capture or manual entry.
    private enum AddEntry {
        case options
        case scan
        case manualEntry
    }

    private func startScanFlow(directTo entry: AddEntry = .options) {
        let flow = ScanFlow(navigationController: navigationController, dependencies: dependencies)
        flow.onFinish = { [weak self, weak flow] in
            self?.childCoordinators.removeAll { $0 === flow }
        }
        childCoordinators.append(flow)
        switch entry {
        case .options: flow.start()
        case .scan: flow.startScan()
        case .manualEntry: flow.startManualEntry()
        }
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
            guard let self else { return }
            do {
                try self.persist(updated, categoryChanged: categoryChanged)
                self.navigationController.popViewController(animated: true)
            } catch {
                self.navigationController.presentErrorAlert(
                    message: "Couldn't save your changes. Please try again.")
            }
        }
        editVC.onDelete = { [weak self] toDelete in
            guard let self else { return }
            do {
                try self.dependencies.receiptStore.delete(id: toDelete.id)
                self.navigationController.popViewController(animated: true)
            } catch {
                self.navigationController.presentErrorAlert(
                    message: "Couldn't delete this receipt. Please try again.")
            }
        }
        navigationController.pushViewController(editVC, animated: true)
    }

    // MARK: - Export

    /// Asks the user which date range to export, then shares the filtered CSV.
    private func exportCSV(from sender: UIBarButtonItem) {
        let receipts = dependencies.receiptStore.allReceipts()
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())

        let sheet = UIAlertController(
            title: "Export receipts",
            message: "Choose which receipts to include.",
            preferredStyle: .actionSheet
        )
        sheet.addAction(UIAlertAction(title: "All receipts", style: .default) { [weak self] _ in
            self?.share(scope: .allTime, receipts: receipts)
        })
        sheet.addAction(UIAlertAction(title: "This month", style: .default) { [weak self] _ in
            self?.share(scope: .month(of: Date()), receipts: receipts)
        })
        sheet.addAction(UIAlertAction(title: "Tax year \(currentYear)", style: .default) { [weak self] _ in
            self?.share(scope: .taxYear(currentYear), receipts: receipts)
        })
        sheet.addAction(UIAlertAction(title: "Tax year \(currentYear - 1)", style: .default) { [weak self] _ in
            self?.share(scope: .taxYear(currentYear - 1), receipts: receipts)
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        // Required so the action sheet has an anchor when shown as a popover on iPad.
        sheet.popoverPresentationController?.barButtonItem = sender
        navigationController.present(sheet, animated: true)
    }

    /// Filters the receipts to the chosen scope, writes a temp CSV, and presents
    /// the share sheet.
    private func share(scope: ReceiptExportScope, receipts: [Receipt]) {
        let filtered = scope.filter(receipts)
        let csv = dependencies.csvExporter.makeCSV(from: filtered)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("receipts.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            navigationController.presentErrorAlert(
                message: "Couldn't prepare the export file. Please try again.")
            return
        }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        navigationController.present(activity, animated: true)
    }

    private func persist(_ receipt: Receipt, categoryChanged: Bool) throws {
        try dependencies.receiptStore.save(receipt)
        if categoryChanged {
            dependencies.categorization.learn(keyword: receipt.merchant, category: receipt.category)
        }
    }
}
