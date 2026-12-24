import Foundation

@MainActor
final class OAuth2Service {
    static let shared = OAuth2Service()
    typealias Completion = (Result<String, Error>) -> Void

    private struct Exchange {
        let id: UUID
        let code: String
        let task: URLSessionDataTask
        var completions: [Completion]
    }

    private var active: Exchange?

    private init() {}

    func fetchOAuthToken(code: String, completion: @escaping Completion) {
        if active?.code == code {
            active?.completions.append(completion)
            return
        }

        if let previous = active {
            active = nil
            previous.task.cancel()
            print("[OAuth2Service]: cancelled - POST /oauth/token")
            DispatchQueue.main.async {
                previous.completions.forEach { $0(.failure(NetworkError.cancelled)) }
            }
        }

        guard let request = makeTokenRequest(code: code) else {
            print("[OAuth2Service]: invalidRequest - POST /oauth/token")
            completion(.failure(NetworkError.invalidRequest))
            return
        }

        // Для последовательности A → B → A сравнения только по коду недостаточно.
        let id = UUID()
        let task = URLSession.shared.objectTask(for: request) { [weak self] (result: Result<OAuthTokenResponseBody, NetworkError>) in
            guard let self, let current = self.active, current.id == id else { return }
            self.active = nil
            let tokenResult = result.flatMap { body -> Result<String, NetworkError> in
                let token = body.accessToken.trimmingCharacters(in: .whitespacesAndNewlines)
                guard body.tokenType.lowercased() == "bearer", !token.isEmpty else {
                    return .failure(.invalidToken)
                }
                return .success(token)
            }
            if case .failure(let error) = tokenResult {
                print("[OAuth2Service]: \(error) - POST /oauth/token")
            }
            let response = tokenResult.mapError { $0 as Error }
            current.completions.forEach { $0(response) }
        }
        active = Exchange(id: id, code: code, task: task, completions: [completion])
        task.resume()
    }

    private func makeTokenRequest(code: String) -> URLRequest? {
        guard !code.isEmpty, Constants.hasCredentials else {
            print("[OAuth2Service]: Missing credentials or authorization code")
            return nil
        }
        guard let url = URL(string: AuthConfiguration.standard.tokenURL) else {
            print("[OAuth2Service]: Invalid token URL")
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
            print("[OAuth2Service]: Cannot encode token request body")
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
