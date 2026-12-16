import UIKit

final class AuthViewController: UIViewController {
    var onSuccess: (() -> Void)?

    private let logo = UIImageView(image: UIImage(resource: .authLogo))
    private let spinner = UIActivityIndicatorView(style: .large)
    private let loginButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Войти", for: .normal)
        button.setTitleColor(UIColor(resource: .feedBackground), for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 17)
        button.backgroundColor = .white
        button.layer.cornerRadius = 16
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(resource: .feedBackground)
        loginButton.addTarget(self, action: #selector(didTapLogin), for: .touchUpInside)
        spinner.accessibilityLabel = "Выполняется вход"
        setupLayout()
    }

    private func setupLayout() {
        for subview in [logo, loginButton, spinner] {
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
            loginButton.heightAnchor.constraint(equalToConstant: 48),

            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    @objc private func didTapLogin() {
        guard !Constants.accessKey.isEmpty, !Constants.secretKey.isEmpty else {
            print("[Auth] Missing Unsplash credentials")
            showError(message: "Для входа укажите ключи приложения в UnsplashKeys.plist.")
            return
        }
        let browser = WebViewViewController()
        browser.delegate = self
        browser.modalPresentationStyle = .fullScreen
        present(browser, animated: true)
    }

    private func setLoading(_ isLoading: Bool) {
        loginButton.isHidden = isLoading
        logo.isHidden = isLoading
        if isLoading {
            spinner.startAnimating()
        } else {
            spinner.stopAnimating()
        }
    }

    private func showError(message: String = "Попробуйте войти ещё раз.") {
        let alert = UIAlertController(title: "Не удалось войти", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alert, animated: true)
    }
}

extension AuthViewController: WebViewViewControllerDelegate {
    func webViewViewController(_ vc: WebViewViewController, didAuthenticateWithCode code: String) {
        setLoading(true)
        vc.dismiss(animated: true) { [weak self] in
            guard let self else { return }
            OAuth2Service.shared.fetchAuthToken(code: code) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let token):
                    OAuth2TokenStorage().token = token
                    self.onSuccess?()
                case .failure:
                    self.setLoading(false)
                    self.showError()
                }
            }
        }
    }

    func webViewViewControllerDidFail(_ vc: WebViewViewController) {
        vc.dismiss(animated: true) { [weak self] in
            self?.showError()
        }
    }
}
