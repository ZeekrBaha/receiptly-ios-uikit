import UIKit

/// Root coordinator and composition root. Builds the shared services and starts
/// the main receipt-list flow.
final class AppCoordinator: Coordinator {
    let navigationController: UINavigationController
    var childCoordinators: [Coordinator] = []

    private let coreDataStack: CoreDataStack

    init(navigationController: UINavigationController, coreDataStack: CoreDataStack = .shared) {
        self.navigationController = navigationController
        self.coreDataStack = coreDataStack
    }

    func start() {
        let dependencies = makeDependencies()
        if DemoDataSeeder.shouldReset {
            DemoDataSeeder.reset(dependencies.receiptStore)
        }
        if DemoDataSeeder.isEnabled {
            DemoDataSeeder.seed(into: dependencies.receiptStore)
        }
        let listCoordinator = ReceiptListCoordinator(
            navigationController: navigationController,
            dependencies: dependencies
        )
        childCoordinators.append(listCoordinator)
        listCoordinator.start()

        if DemoDataSeeder.shouldShowAddForm {
            DispatchQueue.main.async { [weak self] in
                self?.presentDemoAddForm(dependencies: dependencies)
            }
        }
    }

    /// Presents the review form pre-populated as if OCR had read a receipt but was
    /// unsure of the amount — used only for `-showAddForm` screenshots/QA.
    private func presentDemoAddForm(dependencies: AppDependencies) {
        let parsed = ParsedReceipt(merchant: "Whole Foods Market", date: Date(), total: nil)
        let viewModel = ScanReviewViewModel(
            parsed: parsed,
            suggestedCategory: .groceries,
            currencyCode: dependencies.currencyCode,
            imageFilename: nil,
            rawText: nil,
            merchantUncertain: false,
            totalUncertain: true
        )
        let reviewVC = ScanReviewViewController(viewModel: viewModel)
        reviewVC.onCancel = { [weak self] in self?.navigationController.dismiss(animated: true) }
        let nav = UINavigationController(rootViewController: reviewVC)
        navigationController.present(nav, animated: true)
    }

    private func makeDependencies() -> AppDependencies {
        let context = coreDataStack.viewContext
        let ruleStore = MerchantRuleStore(context: context)
        let categorization = CategorizationService(
            builtInRules: MerchantRulesProvider.loadBuiltInRules(),
            overrideStore: ruleStore
        )
        let imageStore = ImageStore()
        return AppDependencies(
            receiptStore: ReceiptStore(context: context, imageStore: imageStore),
            imageStore: imageStore,
            ocrService: OCRService(),
            parser: ReceiptParser(),
            categorization: categorization,
            csvExporter: CSVExporter(),
            currencyCode: Locale.current.currency?.identifier ?? "USD"
        )
    }
}
