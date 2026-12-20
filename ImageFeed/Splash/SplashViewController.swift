import UIKit

final class SplashViewController: UIViewController {
    private let tokenStorage = OAuth2TokenStorage()
    private var isLoadingProfile = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(resource: .feedBackground)
        let logo = UIImageView(image: UIImage(resource: .splashLogo))
        logo.contentMode = .scaleAspectFit
        logo.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(logo)
        NSLayoutConstraint.activate([
            logo.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logo.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            logo.widthAnchor.constraint(equalToConstant: 75),
            logo.heightAnchor.constraint(equalToConstant: 78)
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // После закрытия полноэкранной авторизации сюда возвращаемся уже с токеном.
        guard presentedViewController == nil, !isLoadingProfile else { return }
        // Токен предыдущего спринта не даёт доступа к приватным коллекциям.
        guard let token = tokenStorage.token, tokenStorage.hasCurrentScope else {
            showAuthorization()
            return
        }
        fetchProfile(token)
    }

    private func showAuthorization() {
        let auth = AuthViewController()
        auth.modalPresentationStyle = .fullScreen
        present(auth, animated: false)
    }

    private func fetchProfile(_ token: String) {
        isLoadingProfile = true
        ProfileService.shared.fetchProfile(token) { [weak self] result in
            guard let self else { return }
            self.isLoadingProfile = false
            switch result {
            case .success(let profile):
                ProfileImageService.shared.fetchProfileImageURL(username: profile.username, token: token)
                self.showGallery()
            case .failure(.httpStatus(401)):
                self.tokenStorage.clear()
                self.showAuthorization()
            case .failure:
                self.showRetryAlert(token)
            }
        }
    }

    private func showRetryAlert(_ token: String) {
        let alert = UIAlertController(
            title: "Не удалось загрузить профиль",
            message: "Проверьте подключение к интернету и попробуйте ещё раз.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Повторить", style: .default) { [weak self] _ in
            self?.fetchProfile(token)
        })
        present(alert, animated: true)
    }

    private func showGallery() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let gallery = storyboard.instantiateInitialViewController() as? TabBarController else {
            print("[SplashViewController]: Missing gallery controller")
            return
        }
        view.window?.rootViewController = gallery
    }
}
