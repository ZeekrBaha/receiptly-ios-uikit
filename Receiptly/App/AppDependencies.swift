import Foundation

/// Bundles the shared services so coordinators can pass one value around instead
/// of a long parameter list. Built once in `AppCoordinator`.
struct AppDependencies {
    let receiptStore: ReceiptStoring
    let imageStore: ImageStoring
    let ocrService: OCRServicing
    let parser: ReceiptParsing
    let categorization: CategorizationService
    let csvExporter: CSVExporting
    let currencyCode: String
}
