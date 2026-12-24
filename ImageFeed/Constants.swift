import Foundation

enum Constants {
    static let accessKey = keys["AccessKey"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    static let secretKey = keys["SecretKey"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    static let redirectURI = "urn:ietf:wg:oauth:2.0:oob"
    static let accessScope = "public+read_user+read_collections+write_collections"

    static var hasCredentials: Bool {
        !accessKey.isEmpty && !secretKey.isEmpty
    }

    private static let keys: [String: String] = {
#if DEBUG && targetEnvironment(simulator)
        if AuthConfiguration.testPort != nil {
            return ["AccessKey": "test-client", "SecretKey": "test-secret"]
        }
#endif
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
