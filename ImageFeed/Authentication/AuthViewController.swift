import UIKit

final class AuthViewController: UIViewController {
    private let logo = UIImageView(image: UIImage(resource: .authLogo))
    private var isLoading = false {
        didSet {
            loginButton.isEnabled = !isLoading
            if isLoading {
                UIBlockingProgressHUD.show(in: view)
            } else {
                UIBlockingProgressHUD.dismiss(in: view)
            }
        }
    }

    private let loginButton: UIButton = {
        let button = UIButton(type: .system)
        button.accessibilityIdentifier = "auth.login"
        button.setTitle("Войти", for: .normal)
        button.setTitleColor(UIColor(resource: .feedBackground), for: .normal)
        button.setTitleColor(UIColor(resource: .feedBackground), for: .disabled)
        button.titleLabel?.font = .boldSystemFont(ofSize: 17)
        button.backgroundColor = .white
        button.layer.cornerRadius = 16
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(resource: .feedBackground)
        loginButton.addTarget(self, action: #selector(didTapLogin), for: .touchUpInside)
        setupLayout()
    }

    private func setupLayout() {
        for subview in [logo, loginButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            logo.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logo.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            logo.widthAnchor.constraint(equalToConstant: 60),
            logo.heightAnchor.constraint(equalToConstant: 60),

            loginButton.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            loginButton.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16),
            loginButton.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -90),
            loginButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    @objc private func didTapLogin() {
        guard !isLoading, presentedViewController == nil else { return }
        guard Constants.hasCredentials else {
            print("[AuthViewController]: Missing Unsplash credentials")
            showError(message: "Для входа укажите ключи приложения в UnsplashKeys.plist.")
            return
        }
        let browser = WebViewViewController()
        browser.delegate = self
        browser.modalPresentationStyle = .fullScreen
        present(browser, animated: true)
    }

    private func fetchToken(code: String) {
        isLoading = true
        OAuth2Service.shared.fetchOAuthToken(code: code) { [weak self] result in
            guard let self else { return }
            self.isLoading = false
            guard case .success(let token) = result, OAuth2TokenStorage().save(token) else {
                self.showError()
                return
            }
            self.dismiss(animated: false)
        }
    }

    private func showError(message: String = "Не удалось войти в систему") {
        let alert = UIAlertController(title: "Что-то пошло не так(", message: message, preferredStyle: .alert)
        alert.overrideUserInterfaceStyle = .light
        alert.addAction(UIAlertAction(title: "Ок", style: .default))
        present(alert, animated: true)
    }
}

extension AuthViewController: WebViewViewControllerDelegate {
    func webViewViewController(_ vc: WebViewViewController, didAuthenticateWithCode code: String) {
        vc.dismiss(animated: true) { [weak self] in
            self?.fetchToken(code: code)
        }
    }

    func webViewViewControllerDidFail(_ vc: WebViewViewController) {
        vc.dismiss(animated: true) { [weak self] in
            self?.showError()
        }
    }
}
