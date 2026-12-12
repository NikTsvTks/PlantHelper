import Foundation

struct AppConfiguration {
    let baseURL: URL?

    init(environment: [String: String], configuredURL: String?) {
        let override = environment["PLANTHELPER_API_BASE_URL"] ?? configuredURL
        if let override, !override.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            baseURL = Self.validated(override)
        } else {
            #if DEBUG && targetEnvironment(simulator)
            baseURL = URL(string: "http://localhost:3000")
            #else
            baseURL = nil
            #endif
        }
    }

    static var current: Self {
        Self(
            environment: ProcessInfo.processInfo.environment,
            configuredURL: Bundle.main.object(forInfoDictionaryKey: "PlantHelperAPIBaseURL") as? String
        )
    }

    private static func validated(_ value: String) -> URL? {
        guard var url = URLComponents(string: value.trimmingCharacters(in: .whitespacesAndNewlines)),
              let host = url.host?.lowercased(), !host.isEmpty, let scheme = url.scheme?.lowercased(),
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil else { return nil }
        if scheme != "https" {
            #if DEBUG && targetEnvironment(simulator)
            guard scheme == "http", ["localhost", "127.0.0.1", "::1"].contains(host) else { return nil }
            #else
            return nil
            #endif
        }
        url.scheme = scheme
        url.host = host
        if (scheme == "https" && url.port == 443) || (scheme == "http" && url.port == 80) { url.port = nil }
        url.percentEncodedPath = url.percentEncodedPath.replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        return url.url
    }
}
