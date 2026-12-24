import Foundation
import Network
import XCTest

/// Локальный HTTP-сервер в процессе UI-тестов. WKWebView и URLSession работают как обычно.
final class UnsplashStub {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "ImageFeedUITests.UnsplashStub")
    private let photo: Data

    init() throws {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        listener = try NWListener(using: parameters)
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "photo", withExtension: "jpg"))
        photo = try Data(contentsOf: url)
    }

    func start() throws -> UInt16 {
        let ready = XCTestExpectation(description: "Сервер запущен")
        listener.stateUpdateHandler = { state in
            if case .ready = state { ready.fulfill() }
        }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return }
            connection.start(queue: self.queue)
            self.receive(connection)
        }
        listener.start(queue: queue)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 5), .completed)
        return try XCTUnwrap(listener.port?.rawValue)
    }

    func stop() { listener.cancel() }

    private func receive(_ connection: NWConnection, buffer: Data = Data()) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, _, _ in
            guard let self, let data, !data.isEmpty, buffer.count < 65536 else {
                connection.cancel()
                return
            }
            let request = buffer + data
            let text = String(decoding: request, as: UTF8.self)
            guard let end = text.range(of: "\r\n\r\n") else {
                self.receive(connection, buffer: request)
                return
            }
            let headers = text[..<end.lowerBound].components(separatedBy: "\r\n")
            let length = headers.first { $0.lowercased().hasPrefix("content-length:") }
                .flatMap { Int($0.dropFirst(15).trimmingCharacters(in: .whitespaces)) } ?? 0
            let body = text[end.upperBound...]
            guard body.utf8.count >= length else {
                self.receive(connection, buffer: request)
                return
            }
            let parts = headers[0].split(separator: " ")
            guard parts.count == 3, let url = URLComponents(string: String(parts[1])) else {
                connection.cancel()
                return
            }
            let response: Data
            if url.path == "/me", !headers.contains(where: {
                $0.lowercased() == "authorization: bearer fixture-token"
            }) {
                response = self.http(Data(), status: "401 Unauthorized")
            } else {
                response = self.response(for: "\(parts[0]) \(url.path)", query: url.queryItems, body: body)
            }
            connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
        }
    }

    private func response(for route: String, query: [URLQueryItem]?, body: Substring) -> Data {
        let base = "http://localhost:\(listener.port?.rawValue ?? 0)"
        let json: String
        switch route {
        case "GET /oauth/authorize":
            let html = """
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <style>input,button { display:block; font-size:18px; margin:16px; padding:8px }</style>
            <form>
              <input aria-label="Email" type="email" required>
              <input aria-label="Password" type="password" inputmode="numeric" required>
              <button disabled>Login</button>
            </form>
            <script>
            const form = document.querySelector('form');
            form.oninput = function() {
              this.querySelector('button').disabled = this[0].value !== 'reader@example.test' || this[1].value !== '1234';
            }
            form.onsubmit = function(event) {
              event.preventDefault();
              const state = new URLSearchParams(location.search).get('state');
              location.href = 'https://unsplash.com/oauth/authorize/native?code=sample&state=' + state;
            }
            </script>
            """
            return http(Data(html.utf8), type: "text/html")
        case "POST /oauth/token" where body.contains("code=sample"):
            json = #"{"access_token":"fixture-token","token_type":"bearer"}"#
        case "GET /me":
            json = #"{"username":"reader","first_name":"Анна","last_name":"Орлова","bio":"Снимаю на плёнку"}"#
        case "GET /users/reader":
            json = #"{"profile_image":{"large":null}}"#
        case "GET /photos":
            let rows = (1...9).map { id in
                """
                {"id":"\(id)","width":1152,"height":864,"created_at":"2024-06-10T12:00:00Z",
                 "urls":{"thumb":"\(base)/photo.jpg","full":"\(base)/full.jpg"}}
                """
            }
            json = "[" + rows.joined(separator: ",") + "]"
        case "GET /photo.jpg", "GET /full.jpg":
            return http(photo, type: "image/jpeg")
        case "GET /users/reader/collections":
            json = """
            [{"id":"saved","private":true,"title":"ImageFeed","description":"Избранные фотографии из приложения ImageFeed"}]
            """
        case "POST /collections/saved/add", "DELETE /collections/saved/remove":
            guard let id = query?.first(where: { $0.name == "photo_id" })?.value, Int(id) != nil else {
                return http(Data(), status: "400 Bad Request")
            }
            json = #"{"photo":{"id":"\#(id)"}}"#
        default:
            return http(Data(), status: "404 Not Found")
        }
        return http(Data(json.utf8))
    }

    private func http(_ data: Data, type: String = "application/json", status: String = "200 OK") -> Data {
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(data.count)\r\nConnection: close\r\nCache-Control: no-store\r\n\r\n"
        return Data(header.utf8) + data
    }
}
