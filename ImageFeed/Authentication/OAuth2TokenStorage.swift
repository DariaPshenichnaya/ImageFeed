import Foundation
import SwiftKeychainWrapper

final class OAuth2TokenStorage {
    private let keychain = KeychainWrapper.standard
    private let tokenKey: String
    private let scopeKey: String

    init() {
#if DEBUG && targetEnvironment(simulator)
        if AuthConfiguration.testPort != nil {
            tokenKey = "UITests.OAuth2BearerToken"
            scopeKey = "UITests.OAuth2AccessScope"
            return
        }
#endif
        tokenKey = "OAuth2BearerToken"
        scopeKey = "OAuth2AccessScope"
    }

    var hasCurrentScope: Bool {
        UserDefaults.standard.string(forKey: scopeKey) == Constants.accessScope
    }

    var token: String? {
        if let saved = keychain.string(forKey: tokenKey), !saved.isEmpty {
            return saved
        }

        // Однократный перенос сессии из версии приложения до спринта 11.
        guard let legacy = UserDefaults.standard.string(forKey: tokenKey),
              !legacy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return save(legacy, scope: nil) ? legacy : nil
    }

    func save(_ token: String, scope: String? = Constants.accessScope) -> Bool {
        guard keychain.set(token, forKey: tokenKey, withAccessibility: .whenUnlockedThisDeviceOnly) else {
            print("[OAuth2TokenStorage]: Keychain write failed")
            return false
        }
        UserDefaults.standard.set(scope, forKey: scopeKey)
        UserDefaults.standard.removeObject(forKey: tokenKey)
        return true
    }

    @discardableResult
    func clear() -> Bool {
        UserDefaults.standard.removeObject(forKey: tokenKey)
        guard keychain.removeObject(forKey: tokenKey) else {
            print("[OAuth2TokenStorage]: Keychain removal failed")
            return false
        }
        UserDefaults.standard.removeObject(forKey: scopeKey)
        return true
    }
}
