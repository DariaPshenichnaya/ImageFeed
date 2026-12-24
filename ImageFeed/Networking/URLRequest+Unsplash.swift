import Foundation

extension URLRequest {
    static func unsplash(
        path: String,
        token: String,
        method: String = "GET",
        queryItems: [URLQueryItem] = []
    ) -> URLRequest? {
        guard let baseURL = URL(string: AuthConfiguration.standard.apiBaseURL), !token.isEmpty else { return nil }
        var url = baseURL.appendingPathComponent(path)
        if !queryItems.isEmpty {
            url.append(queryItems: queryItems)
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("v1", forHTTPHeaderField: "Accept-Version")
        return request
    }
}
