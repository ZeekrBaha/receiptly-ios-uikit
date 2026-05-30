import Combine
import PhotosUI
import UIKit
import VisionKit

/// Adds a receipt: presents capture options, runs OCR + parsing + categorization
/// on the captured image, then shows the review form to confirm and save.
final class ScanFlow: NSObject, Coordinator {
    let navigationController: UINavigationController
    var childCoordinators: [Coordinator] = []
    var onFinish: (() -> Void)?

    private let dependencies: AppDependencies
    private var cancellables = Set<AnyCancellable>()

    init(navigationController: UINavigationController, dependencies: AppDependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    /// Presents the full set of add options (scan / import / manual). Used by the
    /// list's floating "+" button.
    func start() {
        let sheet = UIAlertController(title: "Add Receipt", message: nil, preferredStyle: .actionSheet)
        if VNDocumentCameraViewController.isSupported {
            sheet.addAction(UIAlertAction(title: "Scan with Camera", style: .default) { [weak self] _ in
                self?.presentScanner()
            })
        }
        sheet.addAction(UIAlertAction(title: "Import Photo", style: .default) { [weak self] _ in
            self?.presentPhotoPicker()
        })
        sheet.addAction(UIAlertAction(title: "Enter Manually", style: .default) { [weak self] _ in
            self?.startManualEntry()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in
            self?.onFinish?()
        })
        sheet.popoverPresentationController?.sourceView = navigationController.view
        navigationController.present(sheet, animated: true)
    }

    /// Goes straight to capture — the camera scanner when available, otherwise the
    /// photo picker. Used by the empty state's prominent "Scan a receipt" button.
    func startScan() {
        if VNDocumentCameraViewController.isSupported {
            presentScanner()
        } else {
            presentPhotoPicker()
        }
    }

    /// Opens the review form with empty fields for hand entry. Used by the empty
    /// state's "Enter manually" link so it no longer routes through the scan sheet.
    func startManualEntry() {
        showReview(parsed: ParsedReceipt(merchant: nil, date: nil, total: nil),
                   rawText: nil, imageFilename: nil, id: UUID(), fromOCR: false)
    }

    // MARK: - Capture

    private func presentScanner() {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = self
        navigationController.present(scanner, animated: true)
    }

    private func presentPhotoPicker() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        navigationController.present(picker, animated: true)
    }

    // MARK: - Pipeline

    private func process(image: UIImage) {
        let id = UUID()
        let filename = try? dependencies.imageStore.save(image, id: id)

        dependencies.ocrService.recognizeText(in: image)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure = completion {
                        // OCR failed — let the user fill the form by hand, but flag
                        // the fields as unread so they know nothing was captured.
                        self?.showReview(parsed: ParsedReceipt(merchant: nil, date: nil, total: nil),
                                         rawText: nil, imageFilename: filename, id: id, fromOCR: true)
                    }
                },
                receiveValue: { [weak self] lines in
                    guard let self else { return }
                    let parsed = self.dependencies.parser.parse(lines: lines)
                    self.showReview(parsed: parsed,
                                    rawText: lines.joined(separator: "\n"),
                                    imageFilename: filename, id: id, fromOCR: true)
                }
            )
            .store(in: &cancellables)
    }

    private func showReview(parsed: ParsedReceipt, rawText: String?, imageFilename: String?, id: UUID, fromOCR: Bool) {
        let searchText = parsed.merchant ?? rawText ?? ""
        let suggested = dependencies.categorization.category(for: searchText)

        let viewModel = ScanReviewViewModel(
            parsed: parsed,
            suggestedCategory: suggested,
            currencyCode: dependencies.currencyCode,
            imageFilename: imageFilename,
            rawText: rawText,
            id: id,
            // Only flag uncertainty for OCR-driven reviews where a field came back empty.
            merchantUncertain: fromOCR && parsed.merchant == nil,
            totalUncertain: fromOCR && parsed.total == nil
        )
        let reviewVC = ScanReviewViewController(viewModel: viewModel)
        reviewVC.onSave = { [weak self] receipt, categoryChanged in
            self?.save(receipt, categoryChanged: categoryChanged)
        }
        reviewVC.onCancel = { [weak self] in
            self?.navigationController.dismiss(animated: true) { self?.onFinish?() }
        }

        let reviewNav = UINavigationController(rootViewController: reviewVC)
        navigationController.present(reviewNav, animated: true)
    }

    private func save(_ receipt: Receipt, categoryChanged: Bool) {
        do {
            try dependencies.receiptStore.save(receipt)
        } catch {
            // Keep the review form up so the user's entry isn't lost; surface the
            // failure on the presented form rather than dismissing silently.
            navigationController.presentedViewController?
                .presentErrorAlert(message: "Couldn't save this receipt. Please try again.")
            return
        }
        if categoryChanged {
            dependencies.categorization.learn(keyword: receipt.merchant, category: receipt.category)
        }
        navigationController.dismiss(animated: true) { [weak self] in self?.onFinish?() }
    }
}

// MARK: - Document scanner

extension ScanFlow: VNDocumentCameraViewControllerDelegate {
    func documentCameraViewController(
        _ controller: VNDocumentCameraViewController,
        didFinishWith scan: VNDocumentCameraScan
    ) {
        let image = scan.pageCount > 0 ? scan.imageOfPage(at: 0) : nil
        controller.dismiss(animated: true) { [weak self] in
            if let image {
                self?.process(image: image)
            } else {
                self?.onFinish?()
            }
        }
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true) { [weak self] in self?.onFinish?() }
    }

    func documentCameraViewController(
        _ controller: VNDocumentCameraViewController,
        didFailWithError error: Error
    ) {
        controller.dismiss(animated: true) { [weak self] in self?.onFinish?() }
    }
}

// MARK: - Photo picker

extension ScanFlow: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
            picker.dismiss(animated: true) { [weak self] in self?.onFinish?() }
            return
        }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            DispatchQueue.main.async {
                picker.dismiss(animated: true) {
                    if let image = object as? UIImage {
                        self?.process(image: image)
                    } else {
                        self?.onFinish?()
                    }
                }
            }
        }
    }
}
