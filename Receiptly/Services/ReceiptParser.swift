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
    // Matches money amounts with exactly two fractional digits, with either a dot
    // or comma decimal separator (so both 5.40 and the European 3,50 work),
    // optional thousands separators (1,250.00 / 1.250,00), an optional leading
    // currency symbol, and an optional minus sign for refunds. Requiring the two
    // trailing cents keeps us from grabbing phone numbers / quantities.
    // Safe: pattern is a static, hand-verified literal — a compile failure here would be a
    // programmer error caught by any test run, not a runtime input-dependent failure.
    // swiftlint:disable:next force_try
    private static let amountRegex = try! NSRegularExpression(
        pattern: #"-?[$£€]?\s?\d{1,3}(?:[.,]\d{3})*[.,]\d{2}|-?[$£€]?\s?\d+[.,]\d{2}"#
    )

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
        // No explicit total line: take the largest amount, but skip cash-tender and
        // change-due lines — those are typically larger than the actual total.
        return lines
            .filter { !isNoiseLine($0) }
            .flatMap(amounts(in:))
            .max()
    }

    /// A line that names the grand total — excludes "SUBTOTAL" so tax-inclusive
    /// totals win over pre-tax subtotals. Also recognizes card/cash "amount paid".
    private func isGrandTotalLine(_ line: String) -> Bool {
        let upper = line.uppercased()
        if upper.contains("SUBTOTAL") { return false }
        return upper.contains("TOTAL")
            || upper.contains("AMOUNT DUE")
            || upper.contains("BALANCE DUE")
            || upper.contains("AMOUNT PAID")
    }

    /// Cash-tender / change-due lines, ignored when falling back to the largest
    /// amount (a $20 cash payment shouldn't beat a $4.50 total).
    private func isNoiseLine(_ line: String) -> Bool {
        let upper = line.uppercased()
        return upper.contains("CHANGE") || upper.contains("CASH")
    }

    private func amounts(in line: String) -> [Decimal] {
        let range = NSRange(line.startIndex..<line.endIndex, in: line)
        return Self.amountRegex.matches(in: line, range: range).compactMap { match in
            guard let matchRange = Range(match.range, in: line) else { return nil }
            return decimal(from: String(line[matchRange]))
        }
    }

    /// Normalizes a matched token (e.g. "$1.250,00", "-5.40", "3,50") to a Decimal.
    /// The last separator in the token is treated as the decimal point and any
    /// earlier separators as thousands grouping.
    private func decimal(from token: String) -> Decimal? {
        let negative = token.contains("-")
        let kept = token.filter { $0.isNumber || $0 == "." || $0 == "," }
        guard let lastSeparator = kept.lastIndex(where: { $0 == "." || $0 == "," }) else {
            return nil
        }
        let integerPart = kept[..<lastSeparator].filter(\.isNumber)
        let fractionPart = kept[kept.index(after: lastSeparator)...].filter(\.isNumber)
        guard let value = Decimal(string: "\(integerPart).\(fractionPart)") else { return nil }
        return negative ? -value : value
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
