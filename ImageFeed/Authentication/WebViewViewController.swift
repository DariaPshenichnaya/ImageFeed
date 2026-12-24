import UIKit
import WebKit

@MainActor
protocol WebViewViewControllerDelegate: AnyObject {
    func webViewViewController(_ vc: WebViewViewController, didAuthenticateWithCode code: String)
    func webViewViewControllerDidFail(_ vc: WebViewViewController)
}

final class WebViewViewController: UIViewController {
    weak var delegate: WebViewViewControllerDelegate?

    private let webView: WKWebView = {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        return WKWebView(frame: .zero, configuration: configuration)
    }()
    private let progressView = UIProgressView(progressViewStyle: .default)
    private let backButton = UIButton(type: .system)
    private var progressObservation: NSKeyValueObservation?
    private let presenter = WebViewPresenter()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .light
        view.backgroundColor = .white
        webView.accessibilityIdentifier = "auth.webView"
        webView.navigationDelegate = self
        backButton.setImage(UIImage(resource: .back).withRenderingMode(.alwaysTemplate), for: .normal)
        backButton.tintColor = UIColor(resource: .feedBackground)
        backButton.accessibilityLabel = "Назад"
        backButton.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)
        setupLayout()
        presenter.view = self
        observeProgress()
        presenter.viewDidLoad()
    }

    // MARK: - Layout and progress

    private func setupLayout() {
        for subview in [backButton, webView, progressView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            backButton.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            backButton.topAnchor.constraint(equalTo: safeArea.topAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 44),
            backButton.heightAnchor.constraint(equalToConstant: 44),

            webView.topAnchor.constraint(equalTo: backButton.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),

            progressView.topAnchor.constraint(equalTo: webView.topAnchor),
            progressView.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: webView.trailingAnchor)
        ])
    }

    private func observeProgress() {
        progressObservation = webView.observe(\.estimatedProgress, options: [.initial, .new]) { [weak self] _, _ in
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.presenter.progressDidChange(Float(self.webView.estimatedProgress))
            }
        }
    }

    @objc private func didTapBack() {
        presenter.didTapBack()
    }
}

extension WebViewViewController: WebViewViewProtocol {
    func loadRequest(_ request: URLRequest) {
        webView.load(request)
    }

    func setProgress(_ progress: Float, hidden: Bool) {
        progressView.setProgress(progress, animated: true)
        progressView.isHidden = hidden
    }

    func didAuthenticate(code: String) {
        delegate?.webViewViewController(self, didAuthenticateWithCode: code)
    }

    func didFail() {
        delegate?.webViewViewControllerDidFail(self)
    }

    func close() {
        webView.stopLoading()
        dismiss(animated: true)
    }
}

// MARK: - WKNavigationDelegate

extension WebViewViewController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        presenter.shouldAllowNavigation(
            to: navigationAction.request.url,
            isMainFrame: navigationAction.targetFrame?.isMainFrame == true
        ) ? .allow : .cancel
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse
    ) async -> WKNavigationResponsePolicy {
        presenter.shouldAllowResponse(
            statusCode: (navigationResponse.response as? HTTPURLResponse)?.statusCode,
            isMainFrame: navigationResponse.isForMainFrame
        ) ? .allow : .cancel
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        presenter.navigationDidFail(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        presenter.navigationDidFail(error)
    }
}
