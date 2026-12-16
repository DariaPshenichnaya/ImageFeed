import Foundation

final class OAuth2TokenStorage {
    private let tokenKey = "OAuth2BearerToken"

    var token: String? {
        get {
            guard let token = UserDefaults.standard.string(forKey: tokenKey),
                  !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return token
        }
        set {
            UserDefaults.standard.set(newValue, forKey: tokenKey)
        }
    }
}
