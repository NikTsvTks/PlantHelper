import Foundation
import Testing
@testable import PlantHelper

struct HTTPClientTests {
    @Test func buildsRequestAndDecodesResponse() async throws {
        let client = makeClient()
        let endpoint = Endpoint(["items", "a/b"], .post, query: [URLQueryItem(name: "q", value: "red & blue")])
        let data = try await client.execute(endpoint, body: Data("{}".utf8), token: "fixture")
        let result = try JSONDecoder().decode(Echo.self, from: data)
        #expect(result.path == "/api/items/a%2Fb")
        #expect(result.query == "red & blue")
        #expect(result.method == "POST")
        #expect(result.authorized)
    }

    @Test(arguments: [400, 401, 403, 404, 500])
    func statusIsKeptWhenTheErrorBodyIsNotJSON(_ status: Int) async throws {
        let client = makeClient()
        await #expect(throws: NetworkError.http(status)) {
            _ = try await client.execute(Endpoint(["status", String(status)]), body: nil, token: nil)
        }
    }

    @Test func handlesInvalidJSON() async throws {
        let client = makeClient()
        await #expect(throws: NetworkError.decoding) {
            let _: Echo = try await client.send(Endpoint(["invalid-json"]))
        }
    }

    @Test func reportsOfflineAndCancellationSeparately() async throws {
        let client = makeClient()
        await #expect(throws: NetworkError.transport(.notConnectedToInternet)) {
            let _: Echo = try await client.send(Endpoint(["offline"]))
        }
        await #expect(throws: CancellationError.self) {
            let _: Echo = try await client.send(Endpoint(["cancelled"]))
        }
    }

    @Test func unconfiguredServerFailsBeforeMakingRequest() async {
        let client = HTTPClient(baseURL: nil)
        await #expect(throws: NetworkError.configuration) {
            let _: Echo = try await client.send(Endpoint(["plants"]))
        }
    }

    private func makeClient() -> HTTPClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return HTTPClient(
            baseURL: URL(string: "https://planthelper.example.test/api/"),
            session: URLSession(configuration: config)
        )
    }
}

private struct Echo: Codable, Sendable {
    let path: String
    let query: String?
    let method: String?
    let authorized: Bool
}

private final class StubURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let status: Int
        let data: Data
        switch url.lastPathComponent {
        case "offline":
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        case "cancelled":
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            return
        case "invalid-json":
            status = 200
            data = Data("invalid".utf8)
        default:
            if let value = Int(url.lastPathComponent) {
                status = value
                data = Data("not JSON".utf8)
            } else {
                status = 200
                do {
                    data = try JSONEncoder().encode(Echo(
                        path: components.percentEncodedPath, query: components.queryItems?.first?.value,
                        method: request.httpMethod,
                        authorized: request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture"
                    ))
                } catch {
                    client?.urlProtocol(self, didFailWithError: error)
                    return
                }
            }
        }
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
