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
        let listCoordinator = ReceiptListCoordinator(
            navigationController: navigationController,
            dependencies: dependencies
        )
        childCoordinators.append(listCoordinator)
        listCoordinator.start()
    }

    private func makeDependencies() -> AppDependencies {
        let context = coreDataStack.viewContext
        let ruleStore = MerchantRuleStore(context: context)
        let categorization = CategorizationService(
            builtInRules: MerchantRulesProvider.loadBuiltInRules(),
            overrideStore: ruleStore
        )
        return AppDependencies(
            receiptStore: ReceiptStore(context: context),
            imageStore: ImageStore(),
            ocrService: OCRService(),
            parser: ReceiptParser(),
            categorization: categorization,
            csvExporter: CSVExporter(),
            currencyCode: Locale.current.currency?.identifier ?? "USD"
        )
    }
}
