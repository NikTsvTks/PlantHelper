import Foundation
import OSLog

enum AppLog {
    static let networking = Logger(subsystem: "ru.niktsvtks.PlantHelper", category: "networking")
    static let authentication = Logger(subsystem: "ru.niktsvtks.PlantHelper", category: "authentication")
    static let persistence = Logger(subsystem: "ru.niktsvtks.PlantHelper", category: "persistence")
    static let application = Logger(subsystem: "ru.niktsvtks.PlantHelper", category: "application")
}

enum NetworkError: Error, Equatable, Sendable {
    case configuration, invalidRequest, invalidResponse, decoding, rejected
    case http(Int)
    case transport(URLError.Code)
}

enum HTTPMethod: String, Sendable {
    case get = "GET", post = "POST", put = "PUT", delete = "DELETE"
}

struct Endpoint: Sendable {
    let path: [String]
    let method: HTTPMethod
    let query: [URLQueryItem]

    init(_ path: [String], _ method: HTTPMethod = .get, query: [URLQueryItem] = []) {
        self.path = path
        self.method = method
        self.query = query
    }
}

protocol HTTPClientProtocol: Sendable {
    func execute(_ endpoint: Endpoint, body: Data?, token: String?) async throws -> Data
}

extension HTTPClientProtocol {
    func send<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        try await decode(execute(endpoint, body: nil, token: nil))
    }

    func send<T: Decodable & Sendable, Body: Encodable>(
        _ endpoint: Endpoint, body: Body
    ) async throws -> T {
        let data: Data
        do {
            data = try JSONEncoder().encode(body)
        } catch {
            AppLog.networking.error("Request encoding failed")
            throw NetworkError.invalidRequest
        }
        return try await decode(execute(endpoint, body: data, token: nil))
    }

    @concurrent
    private func decode<T: Decodable & Sendable>(_ data: Data) async throws -> T {
        try Task.checkCancellation()
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            AppLog.networking.error("Response decoding failed")
            throw NetworkError.decoding
        }
    }
}

struct HTTPClient: HTTPClientProtocol {
    let baseURL: URL?
    let session: URLSession

    init(baseURL: URL?, session: URLSession? = nil) {
        self.baseURL = baseURL
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 30
        config.httpShouldSetCookies = false
        config.urlCache = nil
        self.session = session ?? URLSession(configuration: config)
    }

    func execute(_ endpoint: Endpoint, body: Data?, token: String?) async throws -> Data {
        try Task.checkCancellation()
        guard let baseURL, var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false),
              components.host != nil else { throw NetworkError.configuration }
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        let path = try endpoint.path.map { segment in
            guard !segment.isEmpty, segment != ".", segment != "..",
                  let escaped = segment.addingPercentEncoding(withAllowedCharacters: allowed)
            else { throw NetworkError.invalidRequest }
            return escaped
        }
        let prefix = components.percentEncodedPath.replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        components.percentEncodedPath = prefix + "/" + path.joined(separator: "/")
        components.queryItems = endpoint.query.isEmpty ? nil : endpoint.query
        guard let url = components.url else { throw NetworkError.invalidRequest }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }

        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request, delegate: NoRedirects())
        } catch {
            if isCancellation(error) || Task.isCancelled { throw CancellationError() }
            let code = (error as? URLError)?.code ?? .unknown
            AppLog.networking.error("Transport error \(code.rawValue, privacy: .public)")
            throw NetworkError.transport(code)
        }
        try Task.checkCancellation()
        guard let response = result.1 as? HTTPURLResponse else { throw NetworkError.invalidResponse }
        guard (200..<300).contains(response.statusCode) else {
            AppLog.networking.notice("HTTP status \(response.statusCode, privacy: .public)")
            throw NetworkError.http(response.statusCode)
        }
        return result.0
    }
}

private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

actor AuthorizedClient: HTTPClientProtocol {
    private let client: any HTTPClientProtocol
    private let token: String
    private let onUnauthorized: @Sendable () async -> Void
    private var active = true
    private var requests: [UUID: Task<Data, Error>] = [:]

    init(client: any HTTPClientProtocol, token: String, onUnauthorized: @escaping @Sendable () async -> Void) {
        self.client = client
        self.token = token
        self.onUnauthorized = onUnauthorized
    }

    func execute(_ endpoint: Endpoint, body: Data?, token: String?) async throws -> Data {
        try Task.checkCancellation()
        guard active else { throw CancellationError() }
        let id = UUID()
        let request = Task { try await client.execute(endpoint, body: body, token: self.token) }
        requests[id] = request
        defer { requests[id] = nil }
        do {
            let data = try await withTaskCancellationHandler {
                try await request.value
            } onCancel: { request.cancel() }
            try Task.checkCancellation()
            guard active else { throw CancellationError() }
            return data
        } catch NetworkError.http(401) {
            try Task.checkCancellation()
            guard active else { throw CancellationError() }
            invalidate()
            await onUnauthorized()
            throw CancellationError()
        }
    }

    func invalidate() {
        active = false
        for request in requests.values { request.cancel() }
        requests.removeAll()
    }
}
