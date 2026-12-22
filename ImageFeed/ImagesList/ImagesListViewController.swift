import UIKit

final class ImagesListViewController: UIViewController {
    private let tableView = UITableView()
    private let service: ImagesListServiceProtocol
    private var displayedPhotoCount = 0
    private let spinner: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.color = .white
        spinner.frame.size.height = 56
        return spinner
    }()

    init(service: ImagesListServiceProtocol) {
        self.service = service
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(resource: .feedBackground)
        setupTableView()
        setupLayout()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(photosDidChange(_:)),
            name: ImagesListService.didChangeNotification,
            object: service
        )
        service.onPageFailure = { [weak self] in
            self?.showLoadButton(title: "Не удалось загрузить фото. Повторить")
        }
        fetchNextPage()
    }

    private func setupTableView() {
        tableView.accessibilityIdentifier = "feed.table"
        tableView.backgroundColor = view.backgroundColor
        tableView.separatorStyle = .none
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 260
        tableView.tableHeaderView = UIView(frame: CGRect(x: 0, y: 0, width: 1, height: 12))
        tableView.contentInset.bottom = 4
        tableView.dataSource = self
        let identifier = ImagesListCell.reuseIdentifier
        tableView.register(UINib(nibName: identifier, bundle: nil), forCellReuseIdentifier: identifier)
    }

    private func setupLayout() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    @objc private func fetchNextPage() {
        guard service.hasNextPage else { return }
        spinner.startAnimating()
        tableView.tableFooterView = spinner
        service.fetchPhotosNextPage()
    }

    private func showLoadButton(title: String) {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.setTitle(title, for: .normal)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.frame.size.height = 56
        button.addTarget(self, action: #selector(fetchNextPage), for: .touchUpInside)
        tableView.tableFooterView = button
    }

    @objc private func photosDidChange(_ notification: Notification) {
        updateTableViewAnimated()
    }

    private func updateTableViewAnimated() {
        tableView.tableFooterView = nil
        let newCount = service.photos.count
        guard newCount > displayedPhotoCount else {
            if service.hasNextPage {
                showLoadButton(title: "Загрузить ещё")
            } else if newCount == 0 {
                tableView.backgroundView = UIImageView(image: UIImage(resource: .photoPlaceholder))
                tableView.backgroundView?.contentMode = .center
            }
            return
        }
        let paths = (displayedPhotoCount..<newCount).map { IndexPath(row: $0, section: 0) }
        tableView.performBatchUpdates({
            self.displayedPhotoCount = newCount
            self.tableView.insertRows(at: paths, with: .automatic)
        }, completion: nil)
    }

    private func changeLike(at indexPath: IndexPath) {
        let container: UIView = tabBarController?.view ?? view
        guard container.isUserInteractionEnabled else { return }
        let photo = service.photos[indexPath.row]
        UIBlockingProgressHUD.show(in: container)
        Task {
            defer { UIBlockingProgressHUD.dismiss(in: container) }
            do {
                try await service.changeLike(photoID: photo.id, isLiked: !photo.isLiked)
                let cell = tableView.cellForRow(at: indexPath) as? ImagesListCell
                cell?.setIsLiked(service.photos[indexPath.row].isLiked)
            } catch {
                let message: String
                if case NetworkError.httpStatus(403) = error {
                    message = "Проверьте доступ к коллекциям Unsplash и попробуйте войти снова."
                } else {
                    message = "Попробуйте ещё раз."
                }
                let alert = UIAlertController(
                    title: "Не удалось изменить лайк",
                    message: message,
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "ОК", style: .default))
                present(alert, animated: true)
            }
        }
    }
}

extension ImagesListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard displayedPhotoCount == service.photos.count,
              indexPath.row == displayedPhotoCount - 1, tableView.tableFooterView == nil else { return }
        fetchNextPage()
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        let photo = service.photos[indexPath.row]
        let controller = SingleImageViewController(photo: photo)
        controller.onDownload = { [weak self] in
            self?.service.trackDownload(of: photo)
        }
        controller.modalPresentationStyle = .fullScreen
        present(controller, animated: true)
    }
}

extension ImagesListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        displayedPhotoCount
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: ImagesListCell.reuseIdentifier,
            for: indexPath
        ) as? ImagesListCell else {
            print("[ImagesList]: Expected ImagesListCell")
            return UITableViewCell()
        }

        let photo = service.photos[indexPath.row]
        cell.configure(photo: photo, date: photo.createdAt.map { dateFormatter.string(from: $0) })
        cell.onLike = { [weak self, weak cell] in
            guard let self, let cell, let path = self.tableView.indexPath(for: cell) else { return }
            self.changeLike(at: path)
        }
        return cell
    }
}
