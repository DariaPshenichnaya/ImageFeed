import Foundation

@MainActor
protocol WebViewViewProtocol: AnyObject {
    func loadRequest(_ request: URLRequest)
    func setProgress(_ progress: Float, hidden: Bool)
    func didAuthenticate(code: String)
    func didFail()
    func close()
}

@MainActor
final class WebViewPresenter {
    weak var view: WebViewViewProtocol?
    private let authHelper: AuthHelper
    private var hasFinished = false

    init(authHelper: AuthHelper = AuthHelper()) {
        self.authHelper = authHelper
    }

    func viewDidLoad() {
        guard let request = authHelper.authRequest() else {
            fail("Cannot create authorization URLRequest")
            return
        }
        view?.loadRequest(request)
    }

    func shouldHideProgress(_ progress: Float) -> Bool {
        progress == 0 || progress >= 1
    }

    func progressDidChange(_ progress: Float) {
        view?.setProgress(progress, hidden: shouldHideProgress(progress))
    }

    func didTapBack() {
        guard !hasFinished else { return }
        hasFinished = true
        view?.close()
    }

    func shouldAllowNavigation(to url: URL?, isMainFrame: Bool) -> Bool {
        guard !hasFinished else { return false }
        guard let url else {
            fail("Missing navigation URL")
            return false
        }
        guard isMainFrame, authHelper.isCallback(url) else { return true }
        guard let code = authHelper.code(from: url) else {
            fail("Invalid OAuth callback")
            return false
        }
        hasFinished = true
        view?.didAuthenticate(code: code)
        return false
    }

    func shouldAllowResponse(statusCode: Int?, isMainFrame: Bool) -> Bool {
        guard !hasFinished else { return false }
        if isMainFrame, let statusCode, statusCode >= 400 {
            fail("HTTP status: \(statusCode)")
            return false
        }
        return true
    }

    func navigationDidFail(_ error: Error) {
        let error = error as NSError
        guard error.domain != NSURLErrorDomain || error.code != NSURLErrorCancelled else { return }
        fail("Navigation error: \(error.code)")
    }

    private func fail(_ message: String) {
        guard !hasFinished else { return }
        hasFinished = true
        print("[WebView]: \(message)")
        view?.didFail()
    }
}
