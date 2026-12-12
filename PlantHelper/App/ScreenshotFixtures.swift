#if DEBUG
import Foundation
import SwiftUI

extension AppContainer {
    static func fixtures(signedIn: Bool = false) -> AppContainer {
        let namespace = "preview-\(UUID().uuidString)"
        let client = ScreenshotClient()
        let session = StoredSession(token: "ui-fixture", user: APIUser(id: "fixture", email: "fixture@example.test"))
        let storage = ScreenshotTokenStorage(value: signedIn ? session : nil)
        let defaults = UserDefaults(suiteName: namespace) ?? .standard
        return AppContainer(
            auth: AuthenticationService(client: client), client: client,
            persistence: SessionPersistence(
                storage: storage, defaults: defaults, namespace: namespace, migrateLegacy: false
            ),
            makeFiles: { _ in PlantFiles(folder: URL.temporaryDirectory.appending(path: namespace)) }
        )
    }
}

@MainActor
private final class ScreenshotTokenStorage: TokenStorageProtocol {
    var value: StoredSession?

    init(value: StoredSession?) { self.value = value }
    func load() throws -> StoredSession? { value }
    func save(_ session: StoredSession) throws { value = session }
    func delete() throws { value = nil }
}

struct ScreenshotClient: HTTPClientProtocol {
    func execute(_ endpoint: Endpoint, body: Data?, token: String?) async throws -> Data {
        try Task.checkCancellation()
        switch (endpoint.method, endpoint.path) {
        case (.get, ["plants"]):
            let plants = [
                record(id: "monstera", name: "Монстера", species: "Monstera deliciosa", room: "Гостиная"),
                record(id: "ficus", name: "Фикус", species: "Ficus benjamina", room: "Кабинет"),
                record(id: "zz", name: "Замиокулькас", species: "Zamioculcas zamiifolia", room: "Спальня")
            ]
            return try JSONEncoder().encode(PlantsResponse(success: true, data: plants, count: plants.count))
        case (.post, ["api", "ai", "general-advice"]):
            let advice = AIAdviceData(
                topic: "Полив", plantName: nil, advice: "Перед поливом проверьте, подсох ли верхний слой грунта.",
                tips: ["Проверяйте грунт на глубине 2–3 см."], warnings: ["Сливайте воду из поддона."],
                nextSteps: ["Отметьте полив в календаре."], timestamp: "2025-10-12T10:00:00Z", model: nil
            )
            return try JSONEncoder().encode(AIAdviceResponse(success: true, message: "", data: advice))
        default: throw NetworkError.http(404)
        }
    }

    private func record(id: String, name: String, species: String, room: String) -> APIPlant {
        let date = "2025-10-12T10:00:00Z"
        return APIPlant(
            id: id, userId: "fixture", name: name, species: species, imageName: nil, imageUrl: nil,
            dateAdded: date, lastWatered: nil, wateringFrequency: "weekly", wateringFrequencyDays: 7,
            notes: "Проверять грунт перед поливом.", isHealthy: true, isWatered: false,
            location: room, createdAt: date, updatedAt: date, deletedAt: nil
        )
    }
}

extension View {
    @MainActor @ViewBuilder
    func fixturePreview() -> some View {
        let app = AppContainer.fixtures(signedIn: true)
        let _ = app.restore()
        if let session = app.session {
            self.environmentObject(app)
                .environmentObject(session.plants)
                .environment(\.plantFiles, session.plants.files)
                .environment(\.aiService, session.ai)
                .task { await session.plants.refresh() }
        }
    }
}
#endif
