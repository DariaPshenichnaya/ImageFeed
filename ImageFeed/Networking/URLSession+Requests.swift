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
                    let reason = Self.decodingDetails(error, data: data)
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

    private static func decodingDetails(_ error: Error, data: Data) -> String {
        let path: [CodingKey]
        let reason: String
        switch error {
        case DecodingError.keyNotFound(let key, let context):
            path = context.codingPath + [key]
            reason = "Missing key"
        case DecodingError.typeMismatch(let type, let context):
            path = context.codingPath
            reason = "Expected \(type)"
        case DecodingError.valueNotFound(let type, let context):
            path = context.codingPath
            reason = "Missing \(type)"
        case DecodingError.dataCorrupted(let context):
            path = context.codingPath
            reason = "Invalid data"
        default:
            return String(describing: type(of: error))
        }

        let location = path.isEmpty ? "$" : path.map(\.stringValue).joined(separator: ".")
        let preview = responsePreview(data, at: path)
        return "\(reason) at \(location), received=\(preview)"
    }

    private static func responsePreview(_ data: Data, at path: [CodingKey]) -> String {
        guard var value = try? JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed) else {
            return "<invalid JSON>"
        }
        for key in path {
            if let index = key.intValue, let array = value as? [Any], array.indices.contains(index) {
                value = array[index]
            } else if let object = value as? [String: Any], let field = object[key.stringValue] {
                value = field
            } else {
                return "<absent>"
            }
        }

        // Не выводим токены, текстовые поля профиля и содержимое вложенных объектов.
        switch value {
        case is NSNull: return "null"
        case let string as String: return string.isEmpty ? "\"\"" : "string (\(string.utf8.count) bytes)"
        case let array as [Any]: return "array (\(array.count) elements)"
        case let object as [String: Any]: return "object (\(object.count) keys)"
        case let number as NSNumber:
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return String(number.boolValue)
            }
            if let key = path.last?.stringValue, key == "width" || key == "height" {
                return number.stringValue
            }
            return "number"
        default: return "<unknown>"
        }
    }
}
