import Foundation

struct AuthConfiguration {
    let apiBaseURL: String
    let authorizationURL: String
    let tokenURL: String
    let callbackPath = "/oauth/authorize/native"

    static let standard: AuthConfiguration = {
#if DEBUG && targetEnvironment(simulator)
        if let port = testPort {
            let base = "http://localhost:\(port)"
            return AuthConfiguration(apiBaseURL: base, authorizationURL: base + "/oauth/authorize", tokenURL: base + "/oauth/token")
        }
#endif
        return AuthConfiguration(
            apiBaseURL: "https://api.unsplash.com",
            authorizationURL: "https://unsplash.com/oauth/authorize",
            tokenURL: "https://unsplash.com/oauth/token"
        )
    }()

#if DEBUG && targetEnvironment(simulator)
    static let testPort = ProcessInfo.processInfo.environment["IMAGEFEED_TEST_PORT"].flatMap { UInt16($0) }
#endif
}
