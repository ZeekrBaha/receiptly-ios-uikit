import Foundation

/// The fixed set of expense categories a receipt can fall into.
/// `rawValue` is what gets persisted in Core Data and written to CSV, so these
/// strings are part of the storage contract — do not rename casually.
enum ExpenseCategory: String, CaseIterable {
    case meals
    case travel
    case fuel
    case lodging
    case office
    case groceries
    case entertainment
    case utilities
    case other

    /// Human-facing label for UI and CSV headers.
    var displayName: String {
        switch self {
        case .meals: return "Meals"
        case .travel: return "Travel"
        case .fuel: return "Fuel"
        case .lodging: return "Lodging"
        case .office: return "Office"
        case .groceries: return "Groceries"
        case .entertainment: return "Entertainment"
        case .utilities: return "Utilities"
        case .other: return "Other"
        }
    }

    /// Safe decode from a persisted/raw string; unknown values fall back to `.other`.
    static func from(rawValue: String?) -> ExpenseCategory {
        guard let rawValue else { return .other }
        return ExpenseCategory(rawValue: rawValue) ?? .other
    }
}
