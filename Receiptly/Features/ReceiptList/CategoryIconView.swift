import UIKit

/// A rounded square tile displaying a category icon.
final class CategoryIconView: UIView {
    private let imageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        backgroundColor = DesignTokens.Colors.accentLightFill
        layer.cornerRadius = DesignTokens.CornerRadius.small
        clipsToBounds = true

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)

        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: 24),
            imageView.heightAnchor.constraint(equalToConstant: 24)
        ])
    }

    func configure(with category: ExpenseCategory) {
        backgroundColor = DesignTokens.CategoryColors.backgroundColor(for: category)
        let iconName = DesignTokens.CategoryColors.iconName(for: category)
        let iconColor = DesignTokens.CategoryColors.iconColor(for: category)
        imageView.image = UIImage(systemName: iconName)
        imageView.tintColor = iconColor
    }
}
