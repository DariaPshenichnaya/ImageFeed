import XCTest
@testable import ImageFeed

@MainActor
final class WebViewTests: XCTestCase {
    private let callback = "https://unsplash.com/oauth/authorize/native"

    func testPresenterCallsLoadRequest() throws {
        let view = WebViewSpy()
        let presenter = WebViewPresenter()
        presenter.view = view

        presenter.viewDidLoad()

        let url = try XCTUnwrap(view.request?.url)
        XCTAssertEqual(url.path, "/oauth/authorize")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        XCTAssertEqual(items?.first { $0.name == "response_type" }?.value, "code")
        XCTAssertFalse(try XCTUnwrap(items?.first { $0.name == "state" }?.value).isEmpty)
    }

    func testProgressHiddenWhenOne() {
        let presenter = WebViewPresenter()
        XCTAssertTrue(presenter.shouldHideProgress(1))
    }

    func testProgressShownOnlyWhileLoading() {
        let presenter = WebViewPresenter()
        let view = WebViewSpy()
        presenter.view = view

        presenter.progressDidChange(0)
        XCTAssertTrue(view.isHidden)
        presenter.progressDidChange(0.5)
        XCTAssertFalse(view.isHidden)
        XCTAssertEqual(view.progress, 0.5)
    }

    func testCodeFromURL() throws {
        let url = try XCTUnwrap(URL(string: callback + "?code=abc%2B123"))
        XCTAssertEqual(AuthHelper().code(from: url), "abc+123")
    }

    func testRejectsInvalidCallbacks() throws {
        let helper = AuthHelper()
        for address in [
            callback + "?code=",
            callback + "?code=abc&state=wrong",
            callback + "?code=abc&error=access_denied",
            "https://example.org/oauth/authorize/native?code=abc",
            "http://unsplash.com/oauth/authorize/native?code=abc",
            "https://unsplash.com:444/oauth/authorize/native?code=abc",
            "https://unsplash.com/login?code=abc"
        ] {
            let url = try XCTUnwrap(URL(string: address))
            XCTAssertNil(helper.code(from: url), address)
        }
    }

    func testOnlyMainFrameCanCompleteAuthorizationAndOnlyOnce() throws {
        let view = WebViewSpy()
        let presenter = WebViewPresenter()
        presenter.view = view
        presenter.viewDidLoad()
        let request = try XCTUnwrap(view.request?.url)
        let items = URLComponents(url: request, resolvingAgainstBaseURL: false)?.queryItems
        let state = try XCTUnwrap(items?.first { $0.name == "state" }?.value)
        let url = try XCTUnwrap(URL(string: callback + "?code=abc&state=\(state)"))

        XCTAssertTrue(presenter.shouldAllowNavigation(to: url, isMainFrame: false))
        XCTAssertTrue(view.codes.isEmpty)
        XCTAssertFalse(presenter.shouldAllowNavigation(to: url, isMainFrame: true))
        XCTAssertFalse(presenter.shouldAllowNavigation(to: url, isMainFrame: true))
        presenter.navigationDidFail(URLError(.timedOut))

        XCTAssertEqual(view.codes, ["abc"])
        XCTAssertEqual(view.failures, 0)
    }

    func testCancelledNavigationAndSubframeErrorDoNotFailLogin() {
        let view = WebViewSpy()
        let presenter = WebViewPresenter()
        presenter.view = view
        presenter.navigationDidFail(URLError(.cancelled))
        XCTAssertTrue(presenter.shouldAllowResponse(statusCode: 404, isMainFrame: false))
        XCTAssertEqual(view.failures, 0)

        XCTAssertFalse(presenter.shouldAllowResponse(statusCode: 500, isMainFrame: true))
        presenter.navigationDidFail(URLError(.timedOut))
        XCTAssertEqual(view.failures, 1)
    }
}

@MainActor
private final class WebViewSpy: WebViewViewProtocol {
    var request: URLRequest?
    var progress: Float?
    var isHidden = false
    var failures = 0
    var codes: [String] = []

    func loadRequest(_ request: URLRequest) { self.request = request }
    func setProgress(_ progress: Float, hidden: Bool) {
        self.progress = progress
        isHidden = hidden
    }
    func didAuthenticate(code: String) { codes.append(code) }
    func didFail() { failures += 1 }
    func close() {}
}
