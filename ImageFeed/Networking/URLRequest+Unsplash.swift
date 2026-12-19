import Foundation

extension URLRequest {
    static func unsplashGET(path: String, token: String) -> URLRequest? {
        guard let baseURL = URL(string: Constants.defaultBaseURLString), !token.isEmpty else { return nil }
        var request = URLRequest(url: baseURL.appendingPathComponent(path), cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("v1", forHTTPHeaderField: "Accept-Version")
        return request
    }
}
