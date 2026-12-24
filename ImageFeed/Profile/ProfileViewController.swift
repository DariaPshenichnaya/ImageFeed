import Kingfisher
import UIKit

final class ProfileViewController: UIViewController {
    private let profile: Profile?
    private let avatar = UIImageView()
    private let nameLabel = UILabel()
    private let loginLabel = UILabel()
    private let bioLabel = UILabel()
    private let logoutButton = UIButton(type: .custom)
    private let placeholder = UIImage(resource: .avatarPlaceholder)

    init(profile: Profile?) {
        self.profile = profile
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        setupLayout()
        updateProfile()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(avatarDidChange(_:)),
            name: ProfileImageService.didChangeNotification,
            object: nil
        )
        updateAvatar()
    }

    private func updateProfile() {
        guard let profile else { return }
        nameLabel.text = profile.name
        loginLabel.text = "@\(profile.username)"
        bioLabel.text = profile.bio
        bioLabel.isHidden = profile.bio?.isEmpty ?? true
    }

    @objc private func avatarDidChange(_ notification: Notification) {
        updateAvatar()
    }

    private func updateAvatar() {
        guard let url = ProfileImageService.shared.avatarURL else { return }
        avatar.kf.setImage(with: url, placeholder: placeholder) { result in
            if case .failure(let error) = result {
                print("[ProfileViewController]: Kingfisher error \(error.errorCode)")
            }
        }
    }

    private func setupViews() {
        view.backgroundColor = UIColor(resource: .feedBackground)
        avatar.image = placeholder
        avatar.contentMode = .scaleAspectFill
        avatar.layer.cornerRadius = 35
        avatar.clipsToBounds = true

        nameLabel.font = .boldSystemFont(ofSize: 23)
        nameLabel.accessibilityIdentifier = "profile.name"
        nameLabel.textColor = .white
        nameLabel.numberOfLines = 0

        loginLabel.font = .systemFont(ofSize: 13)
        loginLabel.accessibilityIdentifier = "profile.login"
        loginLabel.textColor = UIColor(red: 174 / 255, green: 175 / 255, blue: 180 / 255, alpha: 1)

        bioLabel.font = .systemFont(ofSize: 13)
        bioLabel.accessibilityIdentifier = "profile.bio"
        bioLabel.textColor = .white
        bioLabel.numberOfLines = 0

        logoutButton.setImage(UIImage(resource: .logout), for: .normal)
        logoutButton.accessibilityLabel = "Выйти из аккаунта"
        logoutButton.accessibilityIdentifier = "profile.logout"
        logoutButton.addTarget(self, action: #selector(didTapLogout), for: .touchUpInside)
    }

    @objc private func didTapLogout() {
        let alert = UIAlertController(
            title: "Пока, пока!",
            message: "Уверены, что хотите выйти?",
            preferredStyle: .alert
        )
        alert.overrideUserInterfaceStyle = .light
        alert.addAction(UIAlertAction(title: "Нет", style: .cancel))
        alert.addAction(UIAlertAction(title: "Да", style: .default) { [weak self] _ in
            self?.logout()
        })
        present(alert, animated: true)
    }

    private func logout() {
        guard let window = view.window else { return }
        guard OAuth2TokenStorage().clear() else {
            let alert = UIAlertController(
                title: "Не удалось выйти",
                message: "Попробуйте ещё раз.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "ОК", style: .default))
            present(alert, animated: true)
            return
        }
        HTTPCookieStorage.shared.removeCookies(since: .distantPast)
        avatar.kf.cancelDownloadTask()
        ProfileImageService.shared.clear()
        ProfileService.shared.clear()
        window.rootViewController = SplashViewController()
    }

    private func setupLayout() {
        let details = UIStackView(arrangedSubviews: [nameLabel, loginLabel, bioLabel])
        details.axis = .vertical
        details.spacing = 8
        details.setCustomSpacing(0, after: nameLabel)

        for subview in [avatar, details, logoutButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            avatar.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 32),
            avatar.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            avatar.widthAnchor.constraint(equalToConstant: 70),
            avatar.heightAnchor.constraint(equalToConstant: 70),

            logoutButton.centerYAnchor.constraint(equalTo: avatar.centerYAnchor),
            logoutButton.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),
            logoutButton.widthAnchor.constraint(equalToConstant: 44),
            logoutButton.heightAnchor.constraint(equalToConstant: 44),

            loginLabel.heightAnchor.constraint(equalToConstant: 18),
            details.topAnchor.constraint(equalTo: avatar.bottomAnchor, constant: 6),
            details.leadingAnchor.constraint(equalTo: avatar.leadingAnchor),
            details.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16)
        ])
    }
}
