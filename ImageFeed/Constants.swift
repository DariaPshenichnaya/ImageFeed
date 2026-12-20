import Foundation

enum Constants {
    static let accessKey = keys["AccessKey"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    static let secretKey = keys["SecretKey"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    static let redirectURI = "urn:ietf:wg:oauth:2.0:oob"
    static let accessScope = "public+read_user+read_collections+write_collections"
    static let defaultBaseURLString: String = "https://api.unsplash.com"
    static let authorizationURLString = "https://unsplash.com/oauth/authorize"
    static let tokenURLString = "https://unsplash.com/oauth/token"

    static var hasCredentials: Bool {
        !accessKey.isEmpty && !secretKey.isEmpty
    }

    private static let keys: [String: String] = {
        guard let url = Bundle.main.url(forResource: "UnsplashKeys", withExtension: "plist") else {
            print("[Constants]: UnsplashKeys.plist is missing")
            return [:]
        }
        do {
            let data = try Data(contentsOf: url)
            return try PropertyListDecoder().decode([String: String].self, from: data)
        } catch {
            print("[Constants]: Cannot read UnsplashKeys.plist")
            return [:]
        }
    }()
}
