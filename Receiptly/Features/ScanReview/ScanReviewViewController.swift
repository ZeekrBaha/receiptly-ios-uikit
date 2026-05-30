import Combine
import UIKit

/// Editable form shown after a scan (create) or when tapping a receipt (edit).
/// Two-way bound to `ScanReviewViewModel`. The single primary action (Save) lives
/// in a sticky bottom bar; fields OCR was unsure about are flagged for review.
final class ScanReviewViewController: UIViewController {
    /// Called with the receipt to persist and whether the user changed the category
    /// (so the coordinator can learn the override).
    var onSave: ((Receipt, _ categoryChanged: Bool) -> Void)?
    /// Set in edit mode to enable deletion.
    var onDelete: ((Receipt) -> Void)?
    /// Invoked when the user cancels (create mode); the coordinator dismisses.
    var onCancel: (() -> Void)?

    private let viewModel: ScanReviewViewModel
    private var cancellables = Set<AnyCancellable>()

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let merchantField = UITextField()
    private let amountField = UITextField()
    private let datePicker = UIDatePicker()
    private let categoryButton = UIButton(type: .system)

    private let bottomBar = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
    private let totalValueLabel = UILabel()
    private let saveButton = UIButton(type: .system)

    init(viewModel: ScanReviewViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = onDelete == nil ? "New Receipt" : "Edit Receipt"
        view.backgroundColor = DesignTokens.Colors.background
        configureFields()
        configureScroll()
        configureBottomBar()
        configureNavBar()
        bind()
    }

    // MARK: - Fields

    private func configureFields() {
        styleTextField(merchantField)
        merchantField.accessibilityIdentifier = "merchantField"
        merchantField.placeholder = "e.g. Starbucks"
        merchantField.text = viewModel.merchant
        merchantField.addAction(UIAction { [weak self] _ in
            self?.viewModel.merchant = self?.merchantField.text ?? ""
        }, for: .editingChanged)

        styleTextField(amountField)
        amountField.accessibilityIdentifier = "amountField"
        amountField.placeholder = "0.00"
        amountField.keyboardType = .decimalPad
        amountField.font = DesignTokens.Typography.monospacedAmount(size: 17)
        amountField.text = viewModel.totalText
        amountField.addAction(UIAction { [weak self] _ in
            self?.viewModel.totalText = self?.amountField.text ?? ""
        }, for: .editingChanged)

        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .compact
        datePicker.date = viewModel.date
        datePicker.addAction(UIAction { [weak self] _ in
            self?.viewModel.date = self?.datePicker.date ?? Date()
        }, for: .valueChanged)

        categoryButton.contentHorizontalAlignment = .leading
        categoryButton.titleLabel?.font = DesignTokens.Typography.bodyFont
        categoryButton.tintColor = DesignTokens.Colors.textPrimary
        updateCategoryMenu()
    }

    private func styleTextField(_ field: UITextField) {
        field.borderStyle = .none
        field.font = DesignTokens.Typography.bodyFont
        field.textColor = DesignTokens.Colors.textPrimary
        field.backgroundColor = DesignTokens.Colors.surfaceCard
        field.layer.cornerRadius = DesignTokens.CornerRadius.medium
        field.layer.borderWidth = 1
        field.layer.borderColor = UIColor.separator.cgColor
        field.adjustsFontForContentSizeCategory = true
        // Inset the text from the rounded border.
        let pad = UIView(frame: CGRect(x: 0, y: 0, width: DesignTokens.Spacing.md, height: 0))
        field.leftView = pad
        field.leftViewMode = .always
        field.rightView = UIView(frame: CGRect(x: 0, y: 0, width: DesignTokens.Spacing.md, height: 0))
        field.rightViewMode = .always
        field.heightAnchor.constraint(equalToConstant: 48).isActive = true
    }

    private func updateCategoryMenu() {
        let actions = ExpenseCategory.allCases.map { category in
            UIAction(
                title: category.displayName,
                state: category == viewModel.category ? .on : .off
            ) { [weak self] _ in
                self?.viewModel.category = category
                self?.updateCategoryMenu()
            }
        }
        categoryButton.menu = UIMenu(children: actions)
        categoryButton.showsMenuAsPrimaryAction = true
        var config = UIButton.Configuration.plain()
        config.title = viewModel.category.displayName
        config.image = UIImage(systemName: "chevron.up.chevron.down")
        config.imagePlacement = .trailing
        config.imagePadding = DesignTokens.Spacing.sm
        config.baseForegroundColor = DesignTokens.Colors.textPrimary
        config.contentInsets = NSDirectionalEdgeInsets(
            top: 0, leading: DesignTokens.Spacing.md, bottom: 0, trailing: DesignTokens.Spacing.md)
        categoryButton.configuration = config
        categoryButton.backgroundColor = DesignTokens.Colors.surfaceCard
        categoryButton.layer.cornerRadius = DesignTokens.CornerRadius.medium
        categoryButton.layer.borderWidth = 1
        categoryButton.layer.borderColor = UIColor.separator.cgColor
        categoryButton.heightAnchor.constraint(equalToConstant: 48).isActive = true
    }

    // MARK: - Layout

    private func configureScroll() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = DesignTokens.Spacing.lg
        scrollView.addSubview(contentStack)

        contentStack.addArrangedSubview(fieldCard(
            title: "Merchant", control: merchantField, uncertain: viewModel.merchantUncertain))
        contentStack.addArrangedSubview(fieldCard(
            title: "Amount", control: amountField, uncertain: viewModel.totalUncertain))
        contentStack.addArrangedSubview(fieldCard(
            title: "Date", control: datePicker, uncertain: false))
        contentStack.addArrangedSubview(fieldCard(
            title: "Category", control: categoryButton, uncertain: false))

        if onDelete != nil {
            let deleteButton = UIButton(type: .system)
            deleteButton.setTitle("Delete Receipt", for: .normal)
            deleteButton.setTitleColor(.systemRed, for: .normal)
            deleteButton.titleLabel?.font = DesignTokens.Typography.bodyFont
            deleteButton.addAction(UIAction { [weak self] _ in self?.deleteTapped() }, for: .touchUpInside)
            contentStack.addArrangedSubview(deleteButton)
        }

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: DesignTokens.Spacing.lg),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: DesignTokens.Spacing.md),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -DesignTokens.Spacing.md),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -100)
        ])
    }

    /// A labelled field card; when `uncertain`, applies a warning tint and an
    /// exclamation marker so the user knows OCR wasn't confident.
    private func fieldCard(title: String, control: UIView, uncertain: Bool) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = UIFont.preferredFont(forTextStyle: .caption1)
        label.textColor = DesignTokens.Colors.textSecondary
        label.adjustsFontForContentSizeCategory = true

        let header: UIView
        if uncertain {
            let warnIcon = UIImageView(image: UIImage(systemName: "exclamationmark.circle.fill"))
            warnIcon.tintColor = .systemOrange
            warnIcon.setContentHuggingPriority(.required, for: .horizontal)
            let warnLabel = UILabel()
            warnLabel.text = "Check this — OCR wasn't sure"
            warnLabel.font = UIFont.preferredFont(forTextStyle: .caption2)
            warnLabel.textColor = .systemOrange
            warnLabel.adjustsFontForContentSizeCategory = true
            let row = UIStackView(arrangedSubviews: [label, UIView(), warnIcon, warnLabel])
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = DesignTokens.Spacing.xs
            header = row

            if let field = control as? UITextField {
                field.layer.borderColor = UIColor.systemOrange.cgColor
                field.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.08)
            }
        } else {
            header = label
        }

        let stack = UIStackView(arrangedSubviews: [header, control])
        stack.axis = .vertical
        stack.spacing = DesignTokens.Spacing.sm
        return stack
    }

    private func configureBottomBar() {
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomBar)

        let totalCaption = UILabel()
        totalCaption.text = "Total"
        totalCaption.font = UIFont.preferredFont(forTextStyle: .caption1)
        totalCaption.textColor = DesignTokens.Colors.textSecondary

        totalValueLabel.font = DesignTokens.Typography.monospacedAmount(size: 20)
        totalValueLabel.textColor = DesignTokens.Colors.textPrimary
        totalValueLabel.text = viewModel.formattedTotal

        let totalStack = UIStackView(arrangedSubviews: [totalCaption, totalValueLabel])
        totalStack.axis = .vertical
        totalStack.spacing = 2

        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = DesignTokens.Colors.accent
        config.baseForegroundColor = .white
        config.title = "Save"
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(
            top: 12, leading: DesignTokens.Spacing.lg, bottom: 12, trailing: DesignTokens.Spacing.lg)
        saveButton.configuration = config
        saveButton.accessibilityIdentifier = "saveButton"
        saveButton.addAction(UIAction { [weak self] _ in self?.saveTapped() }, for: .touchUpInside)
        // Subtle press animation on the primary action.
        saveButton.addAction(UIAction { [weak self] _ in self?.animatePress(self?.saveButton) }, for: .touchDown)

        let bar = UIStackView(arrangedSubviews: [totalStack, UIView(), saveButton])
        bar.axis = .horizontal
        bar.alignment = .center
        bar.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.contentView.addSubview(bar)

        let topBorder = UIView()
        topBorder.translatesAutoresizingMaskIntoConstraints = false
        topBorder.backgroundColor = .separator
        bottomBar.contentView.addSubview(topBorder)

        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topBorder.topAnchor.constraint(equalTo: bottomBar.contentView.topAnchor),
            topBorder.leadingAnchor.constraint(equalTo: bottomBar.contentView.leadingAnchor),
            topBorder.trailingAnchor.constraint(equalTo: bottomBar.contentView.trailingAnchor),
            topBorder.heightAnchor.constraint(equalToConstant: 0.5),

            bar.topAnchor.constraint(equalTo: bottomBar.contentView.topAnchor, constant: DesignTokens.Spacing.md),
            bar.leadingAnchor.constraint(equalTo: bottomBar.contentView.leadingAnchor, constant: DesignTokens.Spacing.md),
            bar.trailingAnchor.constraint(equalTo: bottomBar.contentView.trailingAnchor, constant: -DesignTokens.Spacing.md),
            bar.bottomAnchor.constraint(equalTo: bottomBar.contentView.safeAreaLayoutGuide.bottomAnchor, constant: -DesignTokens.Spacing.sm)
        ])
    }

    private func configureNavBar() {
        // Save is the sticky-bar primary action, so the nav bar only carries Cancel
        // (create mode, presented modally). Edit mode uses the navigation back button.
        if onDelete == nil {
            navigationItem.leftBarButtonItem = UIBarButtonItem(
                barButtonSystemItem: .cancel, target: self, action: #selector(cancelTapped))
        }
    }

    private func bind() {
        Publishers.CombineLatest3(viewModel.$merchant, viewModel.$totalText, viewModel.$category)
            .sink { [weak self] _, _, _ in
                guard let self else { return }
                self.saveButton.isEnabled = self.viewModel.canSave
                self.saveButton.alpha = self.viewModel.canSave ? 1.0 : 0.5
                self.totalValueLabel.text = self.viewModel.formattedTotal
            }
            .store(in: &cancellables)
    }

    // MARK: - Actions

    private func animatePress(_ button: UIButton?) {
        guard let button else { return }
        UIView.animate(withDuration: 0.08, animations: {
            button.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
        }, completion: { _ in
            UIView.animate(withDuration: 0.12) { button.transform = .identity }
        })
    }

    private func saveTapped() {
        guard viewModel.canSave else { return }
        view.endEditing(true)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onSave?(viewModel.makeReceipt(), viewModel.didUserChangeCategory)
    }

    @objc private func cancelTapped() {
        view.endEditing(true)
        onCancel?()
    }

    private func deleteTapped() {
        onDelete?(viewModel.makeReceipt())
    }
}
