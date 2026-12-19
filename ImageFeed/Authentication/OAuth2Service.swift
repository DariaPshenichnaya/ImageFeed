import Foundation

final class OAuth2Service {
    static let shared = OAuth2Service()

    private enum OAuthError: Error {
        case invalidRequest
        case invalidResponse
        case httpStatus(Int)
        case invalidToken
    }

    private init() {}

    func fetchAuthToken(code: String, completion: @escaping (Result<String, Error>) -> Void) {
        func finish(_ result: Result<String, Error>) {
            DispatchQueue.main.async {
                completion(result)
            }
        }

        guard let request = makeTokenRequest(code: code) else {
            print("[OAuth2Service] Cannot create token URLRequest")
            finish(.failure(OAuthError.invalidRequest))
            return
        }

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error {
                print("[OAuth2Service] Network error: \((error as NSError).code)")
                finish(.failure(error))
                return
            }
            guard let response = response as? HTTPURLResponse else {
                print("[OAuth2Service] Missing HTTP response")
                finish(.failure(OAuthError.invalidResponse))
                return
            }
            guard (200...299).contains(response.statusCode) else {
                print("[OAuth2Service] Unsplash HTTP status: \(response.statusCode)")
                finish(.failure(OAuthError.httpStatus(response.statusCode)))
                return
            }
            guard let data, !data.isEmpty else {
                print("[OAuth2Service] Empty response body")
                finish(.failure(OAuthError.invalidResponse))
                return
            }
            do {
                let body = try JSONDecoder().decode(OAuthTokenResponseBody.self, from: data)
                let token = body.accessToken.trimmingCharacters(in: .whitespacesAndNewlines)
                guard body.tokenType.lowercased() == "bearer", !token.isEmpty else {
                    print("[OAuth2Service] Invalid bearer token")
                    finish(.failure(OAuthError.invalidToken))
                    return
                }
                finish(.success(token))
            } catch {
                print("[OAuth2Service] Cannot decode OAuthTokenResponseBody: \(type(of: error))")
                finish(.failure(error))
            }
        }.resume()
    }

    private func makeTokenRequest(code: String) -> URLRequest? {
        guard !code.isEmpty, !Constants.accessKey.isEmpty, !Constants.secretKey.isEmpty else {
            print("[OAuth2Service] Missing credentials or authorization code")
            return nil
        }
        guard let url = URL(string: Constants.tokenURLString) else {
            print("[OAuth2Service] Invalid token URL")
            return nil
        }
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "client_id", value: Constants.accessKey),
            URLQueryItem(name: "client_secret", value: Constants.secretKey),
            URLQueryItem(name: "redirect_uri", value: Constants.redirectURI),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "grant_type", value: "authorization_code")
        ]
        guard let body = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B") else {
            print("[OAuth2Service] Cannot encode token request body")
            return nil
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = Data(body.utf8)
        return request
    }
}
