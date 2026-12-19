import Foundation
import SwiftKeychainWrapper

final class OAuth2TokenStorage {
    private let keychain = KeychainWrapper.standard
    private let tokenKey = "OAuth2BearerToken"

    var token: String? {
        if let saved = keychain.string(forKey: tokenKey), !saved.isEmpty {
            return saved
        }

        // Однократный перенос сессии из версии приложения до спринта 11.
        guard let legacy = UserDefaults.standard.string(forKey: tokenKey),
              !legacy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return save(legacy) ? legacy : nil
    }

    func save(_ token: String) -> Bool {
        guard keychain.set(token, forKey: tokenKey, withAccessibility: .whenUnlockedThisDeviceOnly) else {
            print("[OAuth2TokenStorage]: Keychain write failed")
            return false
        }
        UserDefaults.standard.removeObject(forKey: tokenKey)
        return true
    }

    func clear() {
        UserDefaults.standard.removeObject(forKey: tokenKey)
        if !keychain.removeObject(forKey: tokenKey) {
            print("[OAuth2TokenStorage]: Keychain removal failed")
        }
    }
}
