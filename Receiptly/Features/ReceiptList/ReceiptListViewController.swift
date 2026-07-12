import Combine
import UIKit

/// Shows all receipts in a table with a hero total card, category icons, and a floating action button.
/// Passive: it renders `ReceiptListViewModel` state and forwards taps to the coordinator via closures.
final class ReceiptListViewController: UIViewController {
    private enum Section { case main }

    /// Floating "+" button — shows the full add-options sheet.
    var onAdd: (() -> Void)?
    /// Empty-state "Scan a receipt" — jumps straight to capture.
    var onScan: (() -> Void)?
    /// Empty-state "Enter manually" — opens the blank review form directly.
    var onManualEntry: (() -> Void)?
    /// Passes the tapped bar-button item so the coordinator can anchor an iPad
    /// popover from it.
    var onExport: ((UIBarButtonItem) -> Void)?
    var onSelect: ((Receipt) -> Void)?

    private let viewModel: ReceiptListViewModel
    private let currencyCode: String
    private var cancellables = Set<AnyCancellable>()

    private let tableView = UITableView(frame: .zero, style: .plain)
    private lazy var dataSource = makeDataSource()

    private let totalCard = UIView()
    private let totalLabel = UILabel()
    private let totalAmountLabel = UILabel()

    private let fabButton = UIButton(type: .system)
    private var emptyStateViewController: EmptyStateViewController?

    init(viewModel: ReceiptListViewModel, currencyCode: String) {
        self.viewModel = viewModel
        self.currencyCode = currencyCode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Colors.background
        configureNavigationBar()
        configureTableView()
        configureFAB()
        bind()
    }

    // MARK: - Setup

    private func configureNavigationBar() {
        navigationItem.title = "Receipts"
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
    }

    private func configureTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.separatorStyle = .none
        tableView.backgroundColor = DesignTokens.Colors.background
        tableView.register(ReceiptCell.self, forCellReuseIdentifier: ReceiptCell.reuseID)
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        configureTotalCard()
    }

    private func configureTotalCard() {
        totalCard.translatesAutoresizingMaskIntoConstraints = false
        totalCard.layer.cornerRadius = DesignTokens.CornerRadius.large
        totalCard.clipsToBounds = true

        totalLabel.translatesAutoresizingMaskIntoConstraints = false
        totalLabel.font = DesignTokens.Typography.bodyFont
        totalLabel.adjustsFontForContentSizeCategory = true
        totalLabel.text = "Total this month"

        totalAmountLabel.translatesAutoresizingMaskIntoConstraints = false
        totalAmountLabel.font = DesignTokens.Typography.monospacedAmount(size: 20)
        totalAmountLabel.adjustsFontForContentSizeCategory = true

        totalCard.addSubview(totalLabel)
        totalCard.addSubview(totalAmountLabel)

        NSLayoutConstraint.activate([
            totalLabel.leadingAnchor.constraint(equalTo: totalCard.leadingAnchor, constant: DesignTokens.Spacing.md),
            totalLabel.topAnchor.constraint(equalTo: totalCard.topAnchor, constant: DesignTokens.Spacing.md),

            totalAmountLabel.trailingAnchor.constraint(equalTo: totalCard.trailingAnchor, constant: -DesignTokens.Spacing.md),
            totalAmountLabel.topAnchor.constraint(equalTo: totalCard.topAnchor, constant: DesignTokens.Spacing.md),

            totalLabel.bottomAnchor.constraint(equalTo: totalCard.bottomAnchor, constant: -DesignTokens.Spacing.md),
            totalAmountLabel.bottomAnchor.constraint(equalTo: totalCard.bottomAnchor, constant: -DesignTokens.Spacing.md)
        ])

        let headerView = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: 100))
        totalCard.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(totalCard)

        NSLayoutConstraint.activate([
            totalCard.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: DesignTokens.Spacing.md),
            totalCard.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -DesignTokens.Spacing.md),
            totalCard.topAnchor.constraint(equalTo: headerView.topAnchor, constant: DesignTokens.Spacing.md),
            totalCard.heightAnchor.constraint(greaterThanOrEqualToConstant: 60)
        ])

        tableView.tableHeaderView = headerView
    }

    private func configureFAB() {
        fabButton.translatesAutoresizingMaskIntoConstraints = false
        fabButton.backgroundColor = DesignTokens.Colors.accent
        fabButton.setImage(UIImage(systemName: "plus"), for: .normal)
        fabButton.tintColor = .white
        fabButton.layer.cornerRadius = 28
        fabButton.accessibilityIdentifier = "addReceiptButton"
        fabButton.accessibilityLabel = "Add receipt"
        fabButton.addTarget(self, action: #selector(fabTapped), for: .touchUpInside)

        view.addSubview(fabButton)

        NSLayoutConstraint.activate([
            fabButton.widthAnchor.constraint(equalToConstant: 56),
            fabButton.heightAnchor.constraint(equalToConstant: 56),
            fabButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -DesignTokens.Spacing.md),
            fabButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -DesignTokens.Spacing.md)
        ])
    }

    private func bind() {
        viewModel.$receipts
            .sink { [weak self] receipts in
                self?.apply(receipts)
            }
            .store(in: &cancellables)

        viewModel.errorMessages
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                self?.presentErrorAlert(message: message)
            }
            .store(in: &cancellables)
    }

    // MARK: - Rendering

    private func makeDataSource() -> UITableViewDiffableDataSource<Section, Receipt> {
        UITableViewDiffableDataSource(tableView: tableView) { [currencyCode] tableView, indexPath, receipt in
            // Safe: ReceiptCell is registered for this reuseID; a mismatch is a programmer error.
            // swiftlint:disable:next force_cast
            let cell = tableView.dequeueReusableCell(withIdentifier: ReceiptCell.reuseID, for: indexPath) as! ReceiptCell
            cell.configure(with: receipt, currencyCode: currencyCode)
            return cell
        }
    }

    private func apply(_ receipts: [Receipt]) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Receipt>()
        snapshot.appendSections([.main])
        snapshot.appendItems(receipts, toSection: .main)
        dataSource.apply(snapshot, animatingDifferences: true)

        updateTotalCard(with: receipts)
        updateEmptyState(isEmpty: receipts.isEmpty)
        updateNavigationItems(isEmpty: receipts.isEmpty)
    }

    private func updateTotalCard(with receipts: [Receipt]) {
        let total = viewModel.monthlyTotal
        let amountText = CurrencyFormatter.string(total, code: currencyCode)

        if total == 0 {
            totalCard.backgroundColor = DesignTokens.Colors.surfaceCard
            totalLabel.textColor = DesignTokens.Colors.textSecondary
            totalAmountLabel.textColor = DesignTokens.Colors.textPrimary
            totalCard.layer.borderWidth = 1
            totalCard.layer.borderColor = UIColor(white: 0.9, alpha: 1.0).cgColor
        } else {
            totalCard.backgroundColor = DesignTokens.Colors.accent
            totalLabel.textColor = .white
            totalAmountLabel.textColor = .white
            totalCard.layer.borderWidth = 0
        }

        totalAmountLabel.text = amountText
    }

    private func updateEmptyState(isEmpty: Bool) {
        if isEmpty {
            if emptyStateViewController == nil {
                let empty = EmptyStateViewController()
                empty.onScanTapped = { [weak self] in self?.onScan?() }
                empty.onManualEntryTapped = { [weak self] in self?.onManualEntry?() }
                addChild(empty)
                empty.view.frame = tableView.bounds
                tableView.backgroundView = empty.view
                emptyStateViewController = empty
                empty.didMove(toParent: self)
            }
        } else {
            if let empty = emptyStateViewController {
                empty.removeFromParent()
                empty.view.removeFromSuperview()
                emptyStateViewController = nil
            }
            tableView.backgroundView = nil
        }
    }

    private func updateNavigationItems(isEmpty: Bool) {
        let exportItem = isEmpty ? nil : UIBarButtonItem(
            image: UIImage(systemName: "square.and.arrow.up"),
            style: .plain, target: self, action: #selector(exportTapped))
        exportItem?.accessibilityIdentifier = "exportButton"
        exportItem?.accessibilityLabel = "Export"
        navigationItem.rightBarButtonItem = exportItem
    }

    // MARK: - Actions

    @objc private func fabTapped() {
        onAdd?()
    }

    @objc private func exportTapped(_ sender: UIBarButtonItem) {
        onExport?(sender)
    }
}

extension ReceiptListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let receipt = dataSource.itemIdentifier(for: indexPath) else { return }
        onSelect?(receipt)
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 72
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard let receipt = dataSource.itemIdentifier(for: indexPath) else { return nil }
        let delete = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, done in
            self?.viewModel.deleteReceipt(id: receipt.id)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [delete])
    }
}

/// Receipt row with category icon, merchant/date, and monospaced amount.
private final class ReceiptCell: UITableViewCell {
    static let reuseID = "ReceiptCell"

    private let iconView = CategoryIconView()
    private let merchantLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let amountLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = DesignTokens.Colors.surfaceCard
        selectedBackgroundView?.backgroundColor = DesignTokens.Colors.accentLightFill

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.widthAnchor.constraint(equalToConstant: 40).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 40).isActive = true

        merchantLabel.font = DesignTokens.Typography.bodyFont
        merchantLabel.textColor = DesignTokens.Colors.textPrimary
        merchantLabel.adjustsFontForContentSizeCategory = true

        subtitleLabel.font = DesignTokens.Typography.captionFont
        subtitleLabel.textColor = DesignTokens.Colors.textSecondary
        subtitleLabel.adjustsFontForContentSizeCategory = true

        amountLabel.font = DesignTokens.Typography.monospacedAmount(size: 16)
        amountLabel.textColor = DesignTokens.Colors.textPrimary
        amountLabel.adjustsFontForContentSizeCategory = true
        amountLabel.setContentHuggingPriority(.required, for: .horizontal)

        let textStack = UIStackView(arrangedSubviews: [merchantLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        let row = UIStackView(arrangedSubviews: [iconView, textStack, amountLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = DesignTokens.Spacing.md
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: DesignTokens.Spacing.sm),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -DesignTokens.Spacing.sm),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: DesignTokens.Spacing.md),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -DesignTokens.Spacing.md)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with receipt: Receipt, currencyCode: String) {
        iconView.configure(with: receipt.category)
        merchantLabel.text = receipt.merchant.isEmpty ? "(No name)" : receipt.merchant
        subtitleLabel.text = "\(receipt.category.displayName) · \(Self.dateFormatter.string(from: receipt.date))"
        amountLabel.text = CurrencyFormatter.string(receipt.total, code: currencyCode)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter
    }()
}
