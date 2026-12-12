import Combine
import CryptoKit
import Foundation
import OSLog

@MainActor
struct AppSession: Identifiable {
    let id: UUID
    let plants: PlantStore
    let ai: any AIServiceProtocol
    let client: AuthorizedClient
}

@MainActor
final class AppContainer: ObservableObject {
    @Published private(set) var session: AppSession?
    @Published private(set) var busy = false
    @Published private(set) var sessionError: AppError?

    let auth: any AuthenticationServiceProtocol
    private let client: any HTTPClientProtocol
    private let persistence: SessionPersistence
    private let makeFiles: (String) -> any PlantFilesProtocol
    private var restored = false
    private var failedCleanup: (any PlantFilesProtocol)?

    init(
        auth: any AuthenticationServiceProtocol, client: any HTTPClientProtocol,
        persistence: SessionPersistence, makeFiles: @escaping (String) -> any PlantFilesProtocol
    ) {
        self.auth = auth
        self.client = client
        self.persistence = persistence
        self.makeFiles = makeFiles
    }

    static func live() -> AppContainer {
        #if DEBUG
        let process = ProcessInfo.processInfo
        if process.arguments.contains("-planthelper-fixtures") { return fixtures(signedIn: true) }
        if process.arguments.contains("-planthelper-signed-out-fixture")
            || process.environment["PLANTHELPER_TEST_HOST"] == "1"
            || process.environment["XCTestConfigurationFilePath"] != nil {
            return fixtures()
        }
        #endif

        let url = AppConfiguration.current.baseURL
        let client = HTTPClient(baseURL: url)
        let namespace = hash(url?.absoluteString ?? "unconfigured")
        let configAllowsMigration = Bundle.main.object(forInfoDictionaryKey: "PlantHelperMigrateLegacySession") as? String == "YES"
        let migrate = url?.absoluteString == "http://localhost:3000" || (url != nil && configAllowsMigration)
        return AppContainer(
            auth: AuthenticationService(client: client), client: client,
            persistence: SessionPersistence(
                storage: KeychainTokenStorage(account: namespace), defaults: .standard,
                namespace: namespace, migrateLegacy: migrate
            ),
            makeFiles: { scope in
                PlantFiles(
                    folder: URL.applicationSupportDirectory.appending(path: "PlantHelper/\(scope)"),
                    legacyFolder: URL.documentsDirectory
                )
            }
        )
    }

    func restore() {
        guard !restored, session == nil, !busy else { return }
        restored = true
        do {
            if let stored = try persistence.restore() { activate(stored) }
        } catch {
            sessionError = ErrorHandler.classify(error)
        }
    }

    func authenticate(email: String, password: String, register: Bool) async throws {
        guard !busy, session == nil else { throw AppError.busy }
        busy = true
        sessionError = nil
        defer { busy = false }
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, !password.isEmpty else { throw AppError.validation("Введите email и пароль.") }
        let response = if register {
            try await auth.register(email: email, password: password)
        } else {
            try await auth.login(email: email, password: password)
        }
        try Task.checkCancellation()
        guard response.success, !response.data.token.isEmpty, !response.data.user.id.isEmpty else {
            throw AppError.authentication
        }
        let stored = StoredSession(token: response.data.token, user: response.data.user)
        try persistence.save(stored)
        activate(stored)
    }

    func logout() async {
        guard let session, !busy else { return }
        busy = true
        defer { busy = false }
        session.plants.invalidate()
        self.session = nil
        sessionError = nil

        do {
            try persistence.clear()
        } catch {
            sessionError = .storage
        }
        await session.client.invalidate()
        await clearFiles(session.plants.files)
    }

    func retryStorage() async {
        guard !busy, session == nil else { return }
        busy = true
        sessionError = nil
        defer { busy = false }
        if let failedCleanup { await clearFiles(failedCleanup) }
        do {
            if let stored = try persistence.restore() { activate(stored) }
        } catch {
            sessionError = .storage
        }
    }

    private func clearFiles(_ files: any PlantFilesProtocol) async {
        do {
            try await files.clear()
            failedCleanup = nil
        } catch {
            AppLog.persistence.error("Session cache could not be removed")
            failedCleanup = files
            sessionError = .storage
        }
    }

    private func activate(_ stored: StoredSession) {
        let id = UUID()
        let scope = Self.hash("\(persistence.namespace):\(stored.user.id)")
        let authorized = AuthorizedClient(client: client, token: stored.token) { [weak self] in
            await self?.expire(id)
        }
        let plants = PlantStore(
            service: PlantService(client: authorized), files: makeFiles(scope),
            userID: stored.user.id, namespace: scope, legacyPlants: persistence.legacyPlants(userID: stored.user.id),
            finishMigration: { [persistence] in persistence.finishMigration(userID: stored.user.id) }
        )
        session = AppSession(id: id, plants: plants, ai: AIService(client: authorized), client: authorized)
    }

    private func expire(_ id: UUID) async {
        guard session?.id == id else { return }
        AppLog.authentication.notice("The server expired the active session")
        await logout()
        if session == nil, sessionError == nil { sessionError = .authentication }
    }

    private static func hash(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
