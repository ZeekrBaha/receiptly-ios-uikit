import Combine
import UIKit

/// Shows all receipts in a table with a running total, plus add/export actions.
/// Passive: it renders `ReceiptListViewModel` state and forwards taps to the
/// coordinator via closures.
final class ReceiptListViewController: UIViewController {
    private enum Section { case main }

    var onAdd: (() -> Void)?
    var onExport: (() -> Void)?
    var onSelect: ((Receipt) -> Void)?

    private let viewModel: ReceiptListViewModel
    private let currencyCode: String
    private var cancellables = Set<AnyCancellable>()

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private lazy var dataSource = makeDataSource()
    private let totalLabel = UILabel()
    private let emptyLabel = UILabel()

    init(viewModel: ReceiptListViewModel, currencyCode: String) {
        self.viewModel = viewModel
        self.currencyCode = currencyCode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Receipts"
        view.backgroundColor = .systemBackground
        configureNavigationBar()
        configureTableView()
        configureEmptyState()
        bind()
    }

    // MARK: - Setup

    private func configureNavigationBar() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add, target: self, action: #selector(addTapped))
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "square.and.arrow.up"),
            style: .plain, target: self, action: #selector(exportTapped))
    }

    private func configureTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.register(ReceiptCell.self, forCellReuseIdentifier: ReceiptCell.reuseID)
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Running-total header.
        let header = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: 56))
        totalLabel.translatesAutoresizingMaskIntoConstraints = false
        totalLabel.font = .preferredFont(forTextStyle: .title2)
        totalLabel.adjustsFontForContentSizeCategory = true
        header.addSubview(totalLabel)
        NSLayoutConstraint.activate([
            totalLabel.leadingAnchor.constraint(equalTo: header.layoutMarginsGuide.leadingAnchor),
            totalLabel.centerYAnchor.constraint(equalTo: header.centerYAnchor)
        ])
        tableView.tableHeaderView = header
    }

    private func configureEmptyState() {
        emptyLabel.text = "No receipts yet.\nTap + to scan or add one."
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.font = .preferredFont(forTextStyle: .body)
    }

    private func bind() {
        viewModel.$receipts
            .sink { [weak self] receipts in
                self?.apply(receipts)
            }
            .store(in: &cancellables)
    }

    // MARK: - Rendering

    private func makeDataSource() -> UITableViewDiffableDataSource<Section, Receipt> {
        UITableViewDiffableDataSource(tableView: tableView) { [currencyCode] tableView, indexPath, receipt in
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

        totalLabel.text = "Total  " + CurrencyFormatter.string(viewModel.total, code: currencyCode)
        tableView.backgroundView = receipts.isEmpty ? emptyLabel : nil
    }

    // MARK: - Actions

    @objc private func addTapped() { onAdd?() }
    @objc private func exportTapped() { onExport?() }
}

extension ReceiptListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let receipt = dataSource.itemIdentifier(for: indexPath) else { return }
        onSelect?(receipt)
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

/// Simple two-line + trailing-amount cell.
private final class ReceiptCell: UITableViewCell {
    static let reuseID = "ReceiptCell"

    private let merchantLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let amountLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator

        merchantLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.font = .preferredFont(forTextStyle: .footnote)
        subtitleLabel.textColor = .secondaryLabel
        amountLabel.font = .preferredFont(forTextStyle: .body)
        amountLabel.textColor = .label
        amountLabel.setContentHuggingPriority(.required, for: .horizontal)

        let textStack = UIStackView(arrangedSubviews: [merchantLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        let row = UIStackView(arrangedSubviews: [textStack, amountLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.layoutMarginsGuide.topAnchor),
            row.bottomAnchor.constraint(equalTo: contentView.layoutMarginsGuide.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with receipt: Receipt, currencyCode: String) {
        merchantLabel.text = receipt.merchant.isEmpty ? "(No name)" : receipt.merchant
        subtitleLabel.text = "\(receipt.category.displayName) · \(Self.dateFormatter.string(from: receipt.date))"
        amountLabel.text = CurrencyFormatter.string(receipt.total, code: receipt.currencyCode)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter
    }()
}
