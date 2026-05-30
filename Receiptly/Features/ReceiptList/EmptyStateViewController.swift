import UIKit

/// Empty state screen shown when no receipts exist.
final class EmptyStateViewController: UIViewController {
    var onScanTapped: (() -> Void)?
    var onManualEntryTapped: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Colors.background
        setupUI()
    }

    private func setupUI() {
        // Icon container
        let iconContainer = UIView()
        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.backgroundColor = DesignTokens.Colors.accentLightFill
        iconContainer.layer.cornerRadius = DesignTokens.CornerRadius.large
        iconContainer.widthAnchor.constraint(equalToConstant: 80).isActive = true
        iconContainer.heightAnchor.constraint(equalToConstant: 80).isActive = true

        let iconImageView = UIImageView()
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.image = UIImage(systemName: "doc.text.viewfinder")
        iconImageView.tintColor = DesignTokens.Colors.accent
        iconImageView.contentMode = .scaleAspectFit
        iconContainer.addSubview(iconImageView)
        NSLayoutConstraint.activate([
            iconImageView.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 32),
            iconImageView.heightAnchor.constraint(equalToConstant: 32)
        ])

        // Headline
        let headline = UILabel()
        headline.translatesAutoresizingMaskIntoConstraints = false
        headline.text = "No receipts yet"
        headline.font = DesignTokens.Typography.titleFont
        headline.textColor = DesignTokens.Colors.textPrimary
        headline.textAlignment = .center
        headline.adjustsFontForContentSizeCategory = true

        // Supporting copy
        let copy = UILabel()
        copy.translatesAutoresizingMaskIntoConstraints = false
        copy.text = "Snap a photo and Receiptly reads the total for you."
        copy.font = DesignTokens.Typography.bodyFont
        copy.textColor = DesignTokens.Colors.textSecondary
        copy.textAlignment = .center
        copy.numberOfLines = 0
        copy.adjustsFontForContentSizeCategory = true

        // Primary button
        let scanButton = UIButton(type: .system)
        scanButton.translatesAutoresizingMaskIntoConstraints = false
        scanButton.backgroundColor = DesignTokens.Colors.accent
        scanButton.layer.cornerRadius = DesignTokens.CornerRadius.medium
        scanButton.clipsToBounds = true
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = DesignTokens.Colors.accent
        config.baseForegroundColor = .white
        config.title = "Scan a receipt"
        config.image = UIImage(systemName: "camera.fill")
        config.imagePadding = DesignTokens.Spacing.sm
        scanButton.configuration = config
        scanButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        scanButton.accessibilityIdentifier = "scanReceiptButton"
        scanButton.addTarget(self, action: #selector(scanTapped), for: .touchUpInside)

        // Secondary link
        let manualButton = UIButton(type: .system)
        manualButton.translatesAutoresizingMaskIntoConstraints = false
        manualButton.setTitle("Enter manually", for: .normal)
        manualButton.setTitleColor(DesignTokens.Colors.accent, for: .normal)
        manualButton.titleLabel?.font = DesignTokens.Typography.bodyFont
        manualButton.accessibilityIdentifier = "enterManuallyButton"
        manualButton.addTarget(self, action: #selector(manualTapped), for: .touchUpInside)

        // Stack
        let stack = UIStackView(arrangedSubviews: [
            iconContainer,
            headline,
            copy,
            scanButton,
            manualButton
        ])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = DesignTokens.Spacing.md
        stack.setCustomSpacing(DesignTokens.Spacing.lg, after: iconContainer)
        stack.setCustomSpacing(DesignTokens.Spacing.sm, after: headline)
        stack.setCustomSpacing(DesignTokens.Spacing.lg, after: copy)

        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: DesignTokens.Spacing.md),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -DesignTokens.Spacing.md),
            scanButton.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
    }

    @objc private func scanTapped() {
        onScanTapped?()
    }

    @objc private func manualTapped() {
        onManualEntryTapped?()
    }
}
