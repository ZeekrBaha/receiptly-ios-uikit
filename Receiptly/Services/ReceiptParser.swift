import Foundation

/// The fields a parser can pull out of raw OCR lines. All optional: the user
/// reviews and fills anything missing before saving, so the parser never guesses.
struct ParsedReceipt: Equatable {
    var merchant: String?
    var date: Date?
    var total: Decimal?
}

protocol ReceiptParsing {
    func parse(lines: [String]) -> ParsedReceipt
}

struct ReceiptParser: ReceiptParsing {
    // Matches money amounts like 5.40, 1,250.00 — requires the trailing cents so we
    // don't grab phone numbers / quantities.
    private static let amountRegex = try! NSRegularExpression(pattern: "[0-9][0-9,]*\\.[0-9]{2}")

    func parse(lines: [String]) -> ParsedReceipt {
        ParsedReceipt(
            merchant: extractMerchant(from: lines),
            date: extractDate(from: lines),
            total: extractTotal(from: lines)
        )
    }

    // MARK: - Merchant

    /// Receipts put the store name at the top, so take the first line that
    /// actually contains letters (skipping blank lines and pure numbers).
    private func extractMerchant(from lines: [String]) -> String? {
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.rangeOfCharacter(from: .letters) != nil {
                return trimmed
            }
        }
        return nil
    }

    // MARK: - Total

    private func extractTotal(from lines: [String]) -> Decimal? {
        // Prefer amounts on a "grand total" line; fall back to the largest amount.
        let totalLineAmounts = lines
            .filter(isGrandTotalLine)
            .flatMap(amounts(in:))
        if let best = totalLineAmounts.max() {
            return best
        }
        return lines.flatMap(amounts(in:)).max()
    }

    /// A line that names the grand total — excludes "SUBTOTAL" so tax-inclusive
    /// totals win over pre-tax subtotals.
    private func isGrandTotalLine(_ line: String) -> Bool {
        let upper = line.uppercased()
        if upper.contains("SUBTOTAL") { return false }
        return upper.contains("TOTAL")
            || upper.contains("AMOUNT DUE")
            || upper.contains("BALANCE DUE")
    }

    private func amounts(in line: String) -> [Decimal] {
        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        return Self.amountRegex.matches(in: line, range: range).compactMap { match in
            guard let r = Range(match.range, in: line) else { return nil }
            let normalized = line[r].replacingOccurrences(of: ",", with: "")
            return Decimal(string: normalized)
        }
    }

    // MARK: - Date

    /// Uses the system data detector, which handles many human date formats
    /// (12/25/2023, Jan 5 2024, etc.) without us hand-listing every pattern.
    private func extractDate(from lines: [String]) -> Date? {
        let text = lines.joined(separator: "\n")
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let match = detector.firstMatch(in: text, range: range)
        return match?.date
    }
}
