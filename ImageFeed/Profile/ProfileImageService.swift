import Foundation

@MainActor
final class ProfileImageService {
    static let shared = ProfileImageService()
    static let didChangeNotification = Notification.Name("ProfileImageService.didChangeNotification")
    private(set) var avatarURL: URL?
    private var task: URLSessionDataTask?

    private struct UserResult: Decodable {
        let profileImage: ProfileImage

        enum CodingKeys: String, CodingKey {
            case profileImage = "profile_image"
        }
    }

    private struct ProfileImage: Decodable {
        let large: String?
        let medium: String?
        let small: String?

        var url: URL? {
            for path in [large, medium, small] {
                if let path, let url = URL(string: path), url.scheme == "https", url.host != nil {
                    return url
                }
            }
            return nil
        }
    }

    private init() {}

    func clear() {
        task?.cancel()
        task = nil
        avatarURL = nil
    }

    func fetchProfileImageURL(username: String, token: String) {
        guard let request = URLRequest.unsplash(path: "users/\(username)", token: token) else {
            print("[ProfileImageService]: invalidRequest - GET /users/:username")
            return
        }

        task = URLSession.shared.objectTask(for: request) { (result: Result<UserResult, NetworkError>) in
            guard ProfileService.shared.profile?.username == username else { return }
            self.task = nil
            switch result {
            case .success(let user):
                guard let url = user.profileImage.url else {
                    print("[ProfileImageService]: invalidAvatarURL - GET /users/:username")
                    return
                }
                self.avatarURL = url
                NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
            case .failure(let error):
                print("[ProfileImageService]: \(error) - GET /users/:username")
            }
        }
        task?.resume()
    }
}
