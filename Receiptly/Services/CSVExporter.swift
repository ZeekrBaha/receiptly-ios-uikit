import Foundation

protocol CSVExporting {
    /// Returns RFC-4180-style CSV text (header + one row per receipt).
    func makeCSV(from receipts: [Receipt]) -> String
}

struct CSVExporter: CSVExporting {
    private static let header = "Date,Merchant,Category,Amount,Currency"

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false  // keep amounts machine-parseable
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    func makeCSV(from receipts: [Receipt]) -> String {
        var rows = [Self.header]
        for receipt in receipts {
            let amount = amountFormatter.string(from: NSDecimalNumber(decimal: receipt.total)) ?? "0.00"
            let fields = [
                dateFormatter.string(from: receipt.date),
                escape(receipt.merchant),
                escape(receipt.category.displayName),
                amount,
                escape(receipt.currencyCode)
            ]
            rows.append(fields.joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }

    /// Quotes a field only if it contains a comma, quote, or newline, doubling any
    /// embedded quotes (RFC 4180).
    private func escape(_ field: String) -> String {
        guard field.contains(",") || field.contains("\"") || field.contains("\n") else {
            return field
        }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
