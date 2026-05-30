import UIKit

/// Minimal coordinator contract: own a navigation controller, a list of child
/// coordinators, and a `start()` entry point. Coordinators handle navigation
/// only — never business logic.
protocol Coordinator: AnyObject {
    var navigationController: UINavigationController { get }
    var childCoordinators: [Coordinator] { get set }
    func start()
}
