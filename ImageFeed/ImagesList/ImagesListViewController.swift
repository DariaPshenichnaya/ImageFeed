import UIKit

final class ImagesListViewController: UIViewController {
    private let tableView = UITableView()
    private let tabBar = UIStackView()
    private let photos = (0..<20).map { UIImage(named: "photo-\($0)") }
    private lazy var likedRows = Set(photos.indices.filter { $0.isMultiple(of: 2) })
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        let backgroundColor = UIColor(named: "FeedBackground") ?? .black
        view.backgroundColor = backgroundColor

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = backgroundColor
        tableView.separatorStyle = .none
        tableView.allowsSelection = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 260
        tableView.contentInset = UIEdgeInsets(top: 12, left: 0, bottom: 4, right: 0)
        tableView.dataSource = self
        tableView.register(ImagesListCell.self, forCellReuseIdentifier: ImagesListCell.reuseIdentifier)

        tabBar.translatesAutoresizingMaskIntoConstraints = false
        tabBar.distribution = .fillEqually
        let feedIcon = makeTabIcon("rectangle.stack.fill", label: "Лента", isSelected: true)
        let profileIcon = makeTabIcon("person.crop.circle.fill", label: "Профиль", isSelected: false)
        tabBar.addArrangedSubview(feedIcon)
        tabBar.addArrangedSubview(profileIcon)

        view.addSubview(tableView)
        view.addSubview(tabBar)
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: tabBar.topAnchor),
            tabBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tabBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabBar.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),
            tabBar.heightAnchor.constraint(equalToConstant: 49)
        ])
    }

    private func makeTabIcon(_ symbol: String, label: String, isSelected: Bool) -> UIImageView {
        let configuration = UIImage.SymbolConfiguration(pointSize: 24)
        let icon = UIImageView(image: UIImage(systemName: symbol, withConfiguration: configuration))
        icon.contentMode = .center
        icon.tintColor = isSelected ? .white : .white.withAlphaComponent(0.5)
        icon.isAccessibilityElement = true
        icon.accessibilityLabel = label
        icon.accessibilityTraits = isSelected ? [.image, .selected] : [.image, .notEnabled]
        return icon
    }
}

extension ImagesListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        photos.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: ImagesListCell.reuseIdentifier,
            for: indexPath
        ) as? ImagesListCell else {
            assertionFailure("Expected ImagesListCell")
            return UITableViewCell()
        }

        let row = indexPath.row
        cell.configure(
            photo: photos[row],
            date: dateFormatter.string(from: Date()),
            isLiked: likedRows.contains(row)
        )
        cell.onLike = { [weak self, weak cell] in
            guard let self, let cell else { return }
            if likedRows.remove(row) == nil {
                likedRows.insert(row)
            }
            cell.setLiked(likedRows.contains(row))
        }
        return cell
    }
}
