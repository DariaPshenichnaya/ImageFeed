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
    private let state = UUID().uuidString
    private var hasFinished = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .light
        view.backgroundColor = .white
        webView.navigationDelegate = self
        backButton.setImage(UIImage(resource: .back).withRenderingMode(.alwaysTemplate), for: .normal)
        backButton.tintColor = UIColor(resource: .feedBackground)
        backButton.accessibilityLabel = "Назад"
        backButton.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)
        setupLayout()
        observeProgress()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard webView.url == nil, !hasFinished else { return }
        guard let request = makeAuthorizationRequest() else {
            fail("Cannot create authorization URLRequest")
            return
        }
        webView.load(request)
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
                self?.updateProgress()
            }
        }
    }

    private func updateProgress() {
        let progress = Float(webView.estimatedProgress)
        progressView.setProgress(progress, animated: true)
        progressView.isHidden = progress == 0 || progress >= 1
    }

    // MARK: - Authorization

    private func makeAuthorizationRequest() -> URLRequest? {
        guard var components = URLComponents(string: Constants.authorizationURLString) else {
            print("[WebView]: Invalid authorization URLComponents")
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "client_id", value: Constants.accessKey),
            URLQueryItem(name: "redirect_uri", value: Constants.redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: Constants.accessScope),
            URLQueryItem(name: "state", value: state)
        ]
        guard let url = components.url else {
            print("[WebView]: Invalid authorization URL")
            return nil
        }
        return URLRequest(url: url)
    }

    @objc private func didTapBack() {
        guard !hasFinished else { return }
        hasFinished = true
        webView.stopLoading()
        dismiss(animated: true)
    }

    private func fail(_ message: String) {
        guard !hasFinished else { return }
        hasFinished = true
        print("[WebView]: \(message)")
        delegate?.webViewViewControllerDidFail(self)
    }

    private func handleCallback(_ url: URL) {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else {
            fail("Missing callback URLComponents or query items")
            return
        }
        // The native out-of-band page may return only the code.
        if let returnedState = items.first(where: { $0.name == "state" }), returnedState.value != state {
            fail("Unexpected OAuth state")
            return
        }
        guard !items.contains(where: { $0.name == "error" }),
              let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty else {
            fail("Unsplash did not return an authorization code")
            return
        }
        hasFinished = true
        delegate?.webViewViewController(self, didAuthenticateWithCode: code)
    }
}

// MARK: - WKNavigationDelegate

extension WebViewViewController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        guard !hasFinished else { return .cancel }
        guard let url = navigationAction.request.url else {
            fail("Missing navigation URL")
            return .cancel
        }
        guard navigationAction.targetFrame?.isMainFrame == true,
              url.scheme == "https", url.host == "unsplash.com", url.port == nil || url.port == 443,
              url.path == "/oauth/authorize/native" else { return .allow }

        handleCallback(url)
        return .cancel
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse
    ) async -> WKNavigationResponsePolicy {
        if navigationResponse.isForMainFrame,
           let response = navigationResponse.response as? HTTPURLResponse, response.statusCode >= 400 {
            fail("HTTP status: \(response.statusCode)")
            return .cancel
        }
        return .allow
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        handleNavigationError(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
        handleNavigationError(error)
    }

    private func handleNavigationError(_ error: Error) {
        let error = error as NSError
        guard error.domain != NSURLErrorDomain || error.code != NSURLErrorCancelled else { return }
        fail("Navigation error: \(error.code)")
    }
}
