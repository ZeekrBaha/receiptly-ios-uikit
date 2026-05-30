import Combine
import UIKit

/// Editable form shown after a scan (create) or when tapping a receipt (edit).
/// Two-way bound to `ScanReviewViewModel`; Save is enabled only when valid.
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

    private let merchantField = UITextField()
    private let amountField = UITextField()
    private let datePicker = UIDatePicker()
    private let categoryButton = UIButton(type: .system)

    init(viewModel: ScanReviewViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = onDelete == nil ? "New Receipt" : "Edit Receipt"
        view.backgroundColor = .systemBackground
        configureFields()
        configureLayout()
        configureNavBar()
        bind()
    }

    // MARK: - Setup

    private func configureFields() {
        merchantField.placeholder = "Merchant"
        merchantField.borderStyle = .roundedRect
        merchantField.text = viewModel.merchant
        merchantField.addAction(UIAction { [weak self] _ in
            self?.viewModel.merchant = self?.merchantField.text ?? ""
        }, for: .editingChanged)

        amountField.placeholder = "Amount"
        amountField.borderStyle = .roundedRect
        amountField.keyboardType = .decimalPad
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
        updateCategoryMenu()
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
        categoryButton.setTitle("Category: \(viewModel.category.displayName)", for: .normal)
    }

    private func configureLayout() {
        let stack = UIStackView(arrangedSubviews: [
            labeled("Merchant", merchantField),
            labeled("Amount", amountField),
            labeled("Date", datePicker),
            categoryButton
        ])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])

        if onDelete != nil {
            let deleteButton = UIButton(type: .system)
            deleteButton.setTitle("Delete Receipt", for: .normal)
            deleteButton.tintColor = .systemRed
            deleteButton.addAction(UIAction { [weak self] _ in self?.deleteTapped() }, for: .touchUpInside)
            deleteButton.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(deleteButton)
            NSLayoutConstraint.activate([
                deleteButton.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 32),
                deleteButton.centerXAnchor.constraint(equalTo: view.centerXAnchor)
            ])
        }
    }

    private func labeled(_ title: String, _ control: UIView) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .caption1)
        label.textColor = .secondaryLabel
        control.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let stack = UIStackView(arrangedSubviews: [label, control])
        stack.axis = .vertical
        stack.spacing = 4
        stack.alignment = .fill
        return stack
    }

    private func configureNavBar() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .save, target: self, action: #selector(saveTapped))
        // Create mode is presented modally and needs an explicit Cancel; edit mode
        // is pushed and uses the navigation back button.
        if onDelete == nil {
            navigationItem.leftBarButtonItem = UIBarButtonItem(
                barButtonSystemItem: .cancel, target: self, action: #selector(cancelTapped))
        }
    }

    private func bind() {
        // Enable Save only when the form is valid.
        Publishers.CombineLatest3(viewModel.$merchant, viewModel.$totalText, viewModel.$category)
            .sink { [weak self] _, _, _ in
                self?.navigationItem.rightBarButtonItem?.isEnabled = self?.viewModel.canSave ?? false
            }
            .store(in: &cancellables)
    }

    // MARK: - Actions

    @objc private func saveTapped() {
        guard viewModel.canSave else { return }
        view.endEditing(true)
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
