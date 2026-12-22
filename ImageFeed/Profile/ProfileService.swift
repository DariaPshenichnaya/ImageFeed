import Foundation

struct Profile: Decodable {
    let username: String
    let firstName: String?
    let lastName: String?
    let bio: String?

    private enum CodingKeys: String, CodingKey {
        case username, bio
        case firstName = "first_name"
        case lastName = "last_name"
    }

    var name: String {
        let fullName = [firstName, lastName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return fullName.isEmpty ? username : fullName
    }
}

@MainActor
final class ProfileService {
    static let shared = ProfileService()
    private(set) var profile: Profile?

    private init() {}

    func clear() {
        profile = nil
    }

    func fetchProfile(_ token: String, completion: @escaping (Result<Profile, NetworkError>) -> Void) {
        guard let request = URLRequest.unsplash(path: "me", token: token) else {
            print("[ProfileService]: invalidRequest - GET /me")
            completion(.failure(.invalidRequest))
            return
        }

        URLSession.shared.objectTask(for: request) { (result: Result<Profile, NetworkError>) in
            switch result {
            case .success(let profile):
                guard !profile.username.isEmpty, !profile.username.contains("/") else {
                    print("[ProfileService]: invalidProfile - GET /me")
                    completion(.failure(.invalidProfile))
                    return
                }
                self.profile = profile
            case .failure(let error):
                print("[ProfileService]: \(error) - GET /me")
            }
            completion(result)
        }.resume()
    }
}
