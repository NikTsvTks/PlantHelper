import Foundation
import Testing
@testable import PlantHelper

@MainActor
struct AuthenticationTests {
    @Test func loginPublishesOnlyAfterStorageAndLogoutClearsAccount() async throws {
        let storage = MemoryTokenStorage()
        let files = MemoryPlantFiles()
        let persistence = try makePersistence(storage)
        let client = makeClient()
        let app = AppContainer(
            auth: AuthenticationService(client: client), client: client, persistence: persistence,
            makeFiles: { _ in files }
        )
        try await app.authenticate(email: " fixture@example.test ", password: "example", register: false)
        let session = try #require(app.session)
        #expect(storage.session == sampleSession)
        await session.plants.refresh()
        #expect(session.plants.plants.count == 1)
        await app.logout()
        #expect(app.session == nil)
        #expect(storage.session == nil)
        #expect(session.plants.plants.isEmpty)
        #expect(await files.cleared)
        await #expect(throws: CancellationError.self) { _ = try await session.client.execute(Endpoint(["plants"]), body: nil, token: nil) }
    }

    @Test func rejectsInvalidCredentialsWithoutStoringSession() async throws {
        let storage = MemoryTokenStorage()
        let persistence = try makePersistence(storage)
        let client = ClosureClient { _, _ in throw NetworkError.http(401) }
        let app = AppContainer(
            auth: AuthenticationService(client: client), client: client, persistence: persistence,
            makeFiles: { _ in MemoryPlantFiles() }
        )
        await #expect(throws: NetworkError.http(401)) {
            try await app.authenticate(email: "fixture@example.test", password: "example", register: false)
        }
        #expect(storage.session == nil)
        #expect(app.session == nil)
        #expect(!app.busy)
    }

    @Test func migrationErasesDefaultsOnlyAfterSuccessfulWrite() throws {
        let storage = MemoryTokenStorage()
        let persistence = try makePersistence(storage)
        persistence.defaults.set(sampleSession.token, forKey: SessionPersistence.legacyToken)
        persistence.defaults.set(try JSONEncoder().encode(sampleSession.user), forKey: SessionPersistence.legacyUser)
        storage.fails = true
        #expect(throws: TokenStorageError.invalidData) { _ = try persistence.restore() }
        #expect(persistence.defaults.string(forKey: SessionPersistence.legacyToken) == sampleSession.token)
        storage.fails = false
        #expect(try persistence.restore() == sampleSession)
        #expect(storage.session == sampleSession)
        #expect(persistence.defaults.object(forKey: SessionPersistence.legacyToken) == nil)
        #expect(persistence.defaults.object(forKey: SessionPersistence.legacyUser) == nil)
    }

    @Test func logoutFailureCannotResurrectPersistedToken() throws {
        let storage = MemoryTokenStorage()
        let persistence = try makePersistence(storage)
        try persistence.save(sampleSession)
        storage.fails = true
        #expect(throws: TokenStorageError.invalidData) { try persistence.clear() }
        #expect(throws: TokenStorageError.invalidData) { _ = try persistence.restore() }
        storage.fails = false
        #expect(try persistence.restore() == nil)
        #expect(storage.session == nil)
    }

    @Test func authenticated401ExpiresSessionAndPurgesCache() async throws {
        let storage = MemoryTokenStorage()
        let files = MemoryPlantFiles()
        let persistence = try makePersistence(storage)
        try persistence.save(sampleSession)
        let client = ClosureClient { _, _ in throw NetworkError.http(401) }
        let app = AppContainer(
            auth: AuthenticationService(client: client), client: client, persistence: persistence,
            makeFiles: { _ in files }
        )
        app.restore()
        let session = try #require(app.session)
        await session.plants.refresh()
        #expect(app.session == nil)
        #expect(app.sessionError == .authentication)
        #expect(storage.session == nil)
        #expect(await files.cleared)
    }

    @Test func oldResponseCannotPopulateTheNextAccount() async throws {
        let storage = MemoryTokenStorage()
        let persistence = try makePersistence(storage)
        let oldRequest = Gate<Data>()
        let client = ClosureClient { endpoint, token in
            guard endpoint.path == ["plants"] else { throw NetworkError.http(404) }
            if token == "first-session" { return try await oldRequest.wait() }
            guard token == "second-session" else { throw NetworkError.http(401) }
            return try JSONEncoder().encode(PlantsResponse(
                success: true, data: [makeDTO(owner: "second", name: "Новый аккаунт")], count: 1
            ))
        }

        var scopes: [String] = []
        let app = AppContainer(
            auth: AccountSwitchAuth(), client: client, persistence: persistence,
            makeFiles: { scope in
                scopes.append(scope)
                return MemoryPlantFiles()
            }
        )
        try await app.authenticate(email: "first@example.test", password: "example", register: false)
        let old = try #require(app.session)
        let load = Task { await old.plants.refresh() }
        let call = await oldRequest.nextCall()
        await app.logout()
        try await app.authenticate(email: "second@example.test", password: "example", register: false)
        let current = try #require(app.session)
        await current.plants.refresh()

        let oldData = try JSONEncoder().encode(PlantsResponse(
            success: true, data: [makeDTO(owner: "first", name: "Предыдущий аккаунт")], count: 1
        ))
        await oldRequest.complete(call, with: oldData)
        await load.value
        #expect(Set(scopes).count == 2)
        #expect(old.plants.plants.isEmpty)
        #expect(current.plants.plants.map(\.name) == ["Новый аккаунт"])
        #expect(app.session?.id == current.id)
    }

    @Test func keychainCanSaveUpdateAndDeleteRealEntry() throws {
        let storage = KeychainTokenStorage(account: UUID().uuidString, service: "ru.niktsvtks.PlantHelper.test")
        #expect(try storage.load() == nil)
        try storage.save(sampleSession)
        do {
            #expect(try storage.load() == sampleSession)
            let replacement = StoredSession(token: "replacement-fixture", user: sampleSession.user)
            try storage.save(replacement)
            #expect(try storage.load() == replacement)
        } catch {
            try storage.delete()
            throw error
        }
        try storage.delete()
        #expect(try storage.load() == nil)
    }

    private var sampleSession: StoredSession {
        StoredSession(token: "fixture", user: APIUser(id: "owner", email: "fixture@example.test"))
    }

    private func makePersistence(_ storage: MemoryTokenStorage) throws -> SessionPersistence {
        let namespace = UUID().uuidString
        return SessionPersistence(
            storage: storage, defaults: try #require(UserDefaults(suiteName: namespace)),
            namespace: namespace, migrateLegacy: true
        )
    }

    private func makeClient() -> ClosureClient {
        let fixture = sampleSession
        return ClosureClient { endpoint, token in
            switch endpoint.path {
            case ["auth", "login"]:
                return try JSONEncoder().encode(AuthResponse(
                    success: true, message: "", data: AuthData(token: fixture.token, user: fixture.user)
                ))
            case ["plants"] where token == fixture.token:
                return try JSONEncoder().encode(PlantsResponse(success: true, data: [makeDTO()], count: 1))
            default: throw NetworkError.http(404)
            }
        }
    }
}

@MainActor
private final class MemoryTokenStorage: TokenStorageProtocol {
    var session: StoredSession?
    var fails = false

    func load() throws -> StoredSession? { session }
    func save(_ session: StoredSession) throws {
        if fails { throw TokenStorageError.invalidData }
        self.session = session
    }
    func delete() throws {
        if fails { throw TokenStorageError.invalidData }
        session = nil
    }
}

private struct AccountSwitchAuth: AuthenticationServiceProtocol {
    func login(email: String, password: String) async throws -> AuthResponse {
        let account = email.hasPrefix("first") ? "first" : "second"
        return AuthResponse(
            success: true, message: "", data: AuthData(
                token: account + "-session", user: APIUser(id: account, email: email)
            )
        )
    }

    func register(email: String, password: String) async throws -> AuthResponse {
        throw NetworkError.http(404)
    }

    func forgotPassword(email: String) async throws -> ForgotPasswordResponse {
        throw NetworkError.http(404)
    }

    func resetPassword(token: String, password: String) async throws -> SimpleAPIResponse {
        throw NetworkError.http(404)
    }
}
