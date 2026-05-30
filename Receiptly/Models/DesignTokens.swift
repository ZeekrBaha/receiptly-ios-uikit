import UIKit

/// Centralized design tokens for colors, spacing, and typography.
enum DesignTokens {

    // MARK: - Colors

    enum Colors {
        /// Primary accent: deep green (#0F6E56)
        static let accent = UIColor(named: "AccentColor") ?? UIColor(red: 0.06, green: 0.43, blue: 0.34, alpha: 1.0)

        /// Light accent fill: soft green (#E1F5EE)
        static let accentLightFill = UIColor(named: "AccentLightFill") ?? UIColor(red: 0.88, green: 0.96, blue: 0.93, alpha: 1.0)

        /// Background: off-white (#FAFAF8)
        static let background = UIColor(named: "BackgroundColor") ?? UIColor(red: 0.98, green: 0.98, blue: 0.97, alpha: 1.0)

        /// Card surface: white / dark card
        static let surfaceCard = UIColor(named: "SurfaceCardColor") ?? .systemBackground

        /// Primary text
        static let textPrimary = UIColor(named: "TextPrimaryColor") ?? UIColor(red: 0.09, green: 0.09, blue: 0.10, alpha: 1.0)

        /// Secondary text
        static let textSecondary = UIColor(named: "TextSecondaryColor") ?? UIColor(red: 0.42, green: 0.42, blue: 0.44, alpha: 1.0)
    }

    // MARK: - Spacing (8pt grid)

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
    }

    // MARK: - Typography

    enum Typography {
        static let titleFont = UIFont.preferredFont(forTextStyle: .title2)
        static let bodyFont = UIFont.preferredFont(forTextStyle: .body)
        static let captionFont = UIFont.preferredFont(forTextStyle: .caption1)

        /// Monospaced-digit font for currency so columns of money align. Scaled with
        /// `UIFontMetrics` so it still respects Dynamic Type / accessibility sizes.
        static func monospacedAmount(size: CGFloat = 18) -> UIFont {
            let base = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold)
            return UIFontMetrics(forTextStyle: .body).scaledFont(for: base)
        }
    }

    // MARK: - Category Colors

    enum CategoryColors {
        static func backgroundColor(for category: ExpenseCategory) -> UIColor {
            switch category {
            case .fuel: return UIColor(red: 1.0, green: 0.953, blue: 0.878, alpha: 1.0) // #FFF3E0
            case .meals: return UIColor(red: 0.91, green: 0.961, blue: 0.914, alpha: 1.0) // #E8F5E9
            case .office: return UIColor(red: 0.89, green: 0.949, blue: 0.992, alpha: 1.0) // #E3F2FD
            case .utilities: return UIColor(red: 0.988, green: 0.89, blue: 0.925, alpha: 1.0) // #FCE4EC
            case .travel: return UIColor(red: 0.878, green: 0.949, blue: 0.941, alpha: 1.0) // #E0F2F1
            case .lodging: return UIColor(red: 0.953, green: 0.898, blue: 0.961, alpha: 1.0) // #F3E5F5
            case .groceries: return UIColor(red: 1.0, green: 0.992, blue: 0.906, alpha: 1.0) // #FFFDE7
            case .entertainment: return UIColor(red: 0.941, green: 0.969, blue: 0.765, alpha: 1.0) // #F0F4C3
            case .other: return UIColor(red: 0.961, green: 0.961, blue: 0.961, alpha: 1.0) // #F5F5F5
            }
        }

        static func iconColor(for category: ExpenseCategory) -> UIColor {
            switch category {
            case .fuel: return UIColor(red: 1.0, green: 0.6, blue: 0.0, alpha: 1.0) // #FF9800
            case .meals: return UIColor(red: 0.302, green: 0.671, blue: 0.314, alpha: 1.0) // #4CAF50
            case .office: return UIColor(red: 0.129, green: 0.588, blue: 0.953, alpha: 1.0) // #2196F3
            case .utilities: return UIColor(red: 0.914, green: 0.118, blue: 0.388, alpha: 1.0) // #E91E63
            case .travel: return UIColor(red: 0.0, green: 0.596, blue: 0.533, alpha: 1.0) // #009688
            case .lodging: return UIColor(red: 0.612, green: 0.149, blue: 0.694, alpha: 1.0) // #9C27B0
            case .groceries: return UIColor(red: 0.804, green: 0.882, blue: 0.224, alpha: 1.0) // #CDDC39
            case .entertainment: return UIColor(red: 0.404, green: 0.227, blue: 0.718, alpha: 1.0) // #673AB7
            case .other: return UIColor(red: 0.624, green: 0.624, blue: 0.624, alpha: 1.0) // #9E9E9E
            }
        }

        static func iconName(for category: ExpenseCategory) -> String {
            switch category {
            case .fuel: return "fuelpump.fill"
            case .meals: return "cup.and.saucer.fill"
            case .office: return "building.2.fill"
            case .utilities: return "bolt.fill"
            case .travel: return "airplane"
            case .lodging: return "building.fill"
            case .groceries: return "cart.fill"
            case .entertainment: return "theatermasks.fill"
            case .other: return "receipt.fill"
            }
        }
    }
}
