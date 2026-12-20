import Foundation

enum NetworkError: Error {
    case invalidRequest
    case transport(Int)
    case invalidResponse
    case httpStatus(Int)
    case emptyBody
    case decoding
    case invalidProfile
    case invalidToken
    case cancelled
}

extension URLSession {
    func objectTask<T: Decodable>(
        for request: URLRequest,
        completion: @escaping @MainActor (Result<T, NetworkError>) -> Void
    ) -> URLSessionDataTask {
        data(for: request) { result in
            let decoded = result.flatMap { data -> Result<T, NetworkError> in
                do {
                    return .success(try JSONDecoder().decode(T.self, from: data))
                } catch {
                    // Данные профиля и тело ответа с токеном не должны попадать в лог.
                    let reason = Self.decodingReason(error)
                    print("[URLSession.objectTask]: \(reason) - \(request.httpMethod ?? "HTTP") \(T.self), \(data.count) bytes")
                    return .failure(.decoding)
                }
            }
            Self.fulfillCompletionOnMainThread(decoded, completion: completion)
        }
    }

    private func data(
        for request: URLRequest,
        completion: @escaping (Result<Data, NetworkError>) -> Void
    ) -> URLSessionDataTask {
        dataTask(with: request) { data, response, error in
            let result: Result<Data, NetworkError>
            if let error {
                result = .failure(.transport((error as NSError).code))
            } else if let response = response as? HTTPURLResponse {
                if !(200...299).contains(response.statusCode) {
                    result = .failure(.httpStatus(response.statusCode))
                } else if let data, !data.isEmpty {
                    result = .success(data)
                } else {
                    result = .failure(.emptyBody)
                }
            } else {
                result = .failure(.invalidResponse)
            }
            if case .failure(let error) = result {
                print("[data]: \(error) - \(request.httpMethod ?? "HTTP")")
            }
            completion(result)
        }
    }

    private static func fulfillCompletionOnMainThread<T>(
        _ result: Result<T, NetworkError>,
        completion: @escaping @MainActor (Result<T, NetworkError>) -> Void
    ) {
        DispatchQueue.main.async {
            completion(result)
        }
    }

    private static func decodingReason(_ error: Error) -> String {
        switch error {
        case DecodingError.keyNotFound(let key, let context):
            return "Missing key \((context.codingPath + [key]).map(\.stringValue).joined(separator: "."))"
        case DecodingError.typeMismatch(let type, let context):
            return "Expected \(type) at \(context.codingPath.map(\.stringValue).joined(separator: "."))"
        case DecodingError.valueNotFound(let type, let context):
            return "Missing \(type) at \(context.codingPath.map(\.stringValue).joined(separator: "."))"
        case DecodingError.dataCorrupted(let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            return path.isEmpty ? "Invalid JSON" : "Invalid data at \(path)"
        default:
            return String(describing: type(of: error))
        }
    }
}
