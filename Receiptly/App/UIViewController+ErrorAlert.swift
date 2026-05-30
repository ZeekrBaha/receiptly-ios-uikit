import UIKit

extension UIViewController {
    /// Presents a simple, dismissible error alert. Used to surface failures
    /// (save / delete / export) that would otherwise be silently swallowed.
    func presentErrorAlert(title: String = "Something went wrong", message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
