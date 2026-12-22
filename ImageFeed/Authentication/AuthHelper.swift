import Foundation

final class AuthHelper {
    private let configuration: AuthConfiguration
    private let state = UUID().uuidString

    init(configuration: AuthConfiguration = .standard) {
        self.configuration = configuration
    }

    func authRequest() -> URLRequest? {
        guard var components = URLComponents(string: configuration.authorizationURL) else { return nil }
        components.queryItems = [
            URLQueryItem(name: "client_id", value: Constants.accessKey),
            URLQueryItem(name: "redirect_uri", value: Constants.redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: Constants.accessScope),
            URLQueryItem(name: "state", value: state)
        ]
        guard let url = components.url else { return nil }
        return URLRequest(url: url)
    }

    func isCallback(_ url: URL) -> Bool {
        url.scheme == "https" && url.host == "unsplash.com" &&
            (url.port == nil || url.port == 443) && url.path == configuration.callbackPath
    }

    func code(from url: URL) -> String? {
        guard isCallback(url),
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              !items.contains(where: { $0.name == "error" }),
              let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty else { return nil }
        // Unsplash может вернуть на native-странице только код, без state.
        if let returnedState = items.first(where: { $0.name == "state" }), returnedState.value != state {
            return nil
        }
        return code
    }
}
