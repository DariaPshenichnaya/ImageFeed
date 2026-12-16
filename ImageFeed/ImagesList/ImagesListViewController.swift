import UIKit

final class ImagesListViewController: UIViewController {
    private let tableView = UITableView()
    private let showImageSegue = "ShowSingleImage"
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

        let backgroundColor = UIColor(resource: .feedBackground)
        view.backgroundColor = backgroundColor

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = backgroundColor
        tableView.separatorStyle = .none
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 260
        tableView.contentInset = UIEdgeInsets(top: 12, left: 0, bottom: 4, right: 0)
        tableView.dataSource = self
        tableView.register(ImagesListCell.self, forCellReuseIdentifier: ImagesListCell.reuseIdentifier)

        view.addSubview(tableView)
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == showImageSegue,
              let controller = segue.destination as? SingleImageViewController,
              let photo = sender as? UIImage else { return }
        controller.image = photo
    }
}

extension ImagesListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        guard let photo = photos[indexPath.row] else { return }
        performSegue(withIdentifier: showImageSegue, sender: photo)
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
            print("[ImagesList] Expected ImagesListCell")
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
