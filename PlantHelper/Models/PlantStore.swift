import Combine
import Foundation
import OSLog

@MainActor
final class PlantStore: ObservableObject {
    enum Phase: Equatable {
        case idle, loading, loaded, failed(AppError)
    }

    @Published private(set) var plants: [Plant] = []
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var isMutating = false
    @Published var mutationError: AppError?
    @Published private(set) var localStorageFailed = false

    let files: any PlantFilesProtocol
    private let service: any PlantServiceProtocol
    private let userID: String
    private let adapter: PlantAdapter
    private var legacy: [String: Plant]
    private var finishMigration: (() -> Void)?
    private var active = true
    private var hasLoadedCache = false
    private var generation = UUID()
    private var revision = 0
    private var isPruning = false
    private var unconfirmedPhotos: Set<String> = []

    init(
        service: any PlantServiceProtocol, files: any PlantFilesProtocol, userID: String, namespace: String,
        legacyPlants: [Plant] = [], finishMigration: (() -> Void)? = nil
    ) {
        self.service = service
        self.files = files
        self.userID = userID
        self.adapter = PlantAdapter(namespace: namespace)
        self.legacy = Self.byServerID(legacyPlants)
        self.finishMigration = finishMigration
    }

    func refresh() async {
        guard active, !isMutating, !isPruning, !Task.isCancelled else { return }
        let request = UUID()
        generation = request
        phase = .loading
        defer {
            if current(request), phase == .loading { phase = plants.isEmpty ? .idle : .loaded }
        }

        if !hasLoadedCache {
            do {
                let cached = try await files.load()
                guard current(request), !Task.isCancelled else { return }
                plants = cached
                hasLoadedCache = true
            } catch {
                guard current(request), !Task.isCancelled else { return }
                reportStorageError()
                hasLoadedCache = true
            }
        }

        do {
            let response = try await service.getPlants()
            guard current(request), !Task.isCancelled else { return }
            let existing = Self.byServerID(plants)
            var seen = Set<String>()
            let updated = try response.map { dto in
                try verify(dto)
                guard seen.insert(dto.id).inserted else { throw AppError.data }
                return try adapter.plant(from: dto, preserving: existing[dto.id] ?? legacy[dto.id])
            }

            var migrationSucceeded = true
            for record in updated {
                guard current(request), !Task.isCancelled else { return }
                if let id = record.serverId, let name = record.imageName, legacy[id]?.imageName == name {
                    do {
                        try await files.importPhoto(named: name)
                    } catch {
                        guard current(request) else { return }
                        migrationSucceeded = false
                        reportStorageError()
                    }
                }
            }

            guard current(request), !Task.isCancelled else { return }
            plants = updated
            phase = .loaded
            if await persist(), current(request), !Task.isCancelled {
                if migrationSucceeded {
                    legacy.removeAll()
                    finishMigration?()
                    finishMigration = nil
                }
                unconfirmedPhotos.removeAll()
                await prunePhotos()
            }
        } catch {
            guard current(request), !Task.isCancelled, let issue = ErrorHandler.classify(error) else { return }
            phase = .failed(issue)
        }
    }

    func addPlant(_ plant: Plant, photo: Data? = nil) async throws {
        try await mutate {
            let submitted = try await withPhoto(photo, for: plant)
            let dto = try await service.createPlant(PlantAdapter.createRequest(submitted))
            try checkActive()
            try verify(dto)
            guard !plants.contains(where: { $0.serverId == dto.id }) else { throw AppError.data }
            plants.append(try adapter.plant(from: dto))
        }
    }

    func updatePlant(_ plant: Plant, photo: Data? = nil) async throws {
        try await mutate {
            let index = try index(for: plant)
            let id = try serverID(at: index)
            let submitted = try await withPhoto(photo, for: plant)
            let dto = try await service.updatePlant(id: id, PlantAdapter.updateRequest(submitted))
            try checkActive()
            try verify(dto, id: id)
            plants[index] = try adapter.plant(from: dto, preserving: plants[index])
        }
    }

    func waterPlant(_ plant: Plant) async throws {
        try await mutate {
            let index = try index(for: plant)
            let id = try serverID(at: index)
            let dto = try await service.waterPlant(id: id)
            try checkActive()
            try verify(dto, id: id)
            plants[index] = try adapter.plant(from: dto, preserving: plants[index])
        }
    }

    func deletePlant(_ plant: Plant) async throws { try await deletePlants([plant]) }

    func deletePlants(_ selection: [Plant]) async throws {
        guard !selection.isEmpty else { return }
        try await mutate {
            // The server deletes one plant at a time. Persist each acknowledged deletion.
            for (offset, plant) in selection.enumerated() {
                let index = try index(for: plant)
                try await service.deletePlant(id: serverID(at: index))
                try checkActive()
                plants.remove(at: index)
                if offset < selection.count - 1, await persist() { await prunePhotos() }
            }
        }
    }

    func report(_ error: Error) {
        if active, let issue = ErrorHandler.classify(error) { mutationError = issue }
    }

    func invalidate() {
        active = false
        plants.removeAll()
        mutationError = nil
        phase = .idle
        legacy.removeAll()
        unconfirmedPhotos.removeAll()
        finishMigration = nil
    }

    private func mutate(_ operation: () async throws -> Void) async throws {
        try checkActive()
        guard !isMutating, !isPruning else { throw AppError.busy }
        isMutating = true
        generation = UUID()
        if phase == .loading { phase = plants.isEmpty ? .idle : .loaded }
        let previouslyUnconfirmed = unconfirmedPhotos
        defer { isMutating = false }
        try await operation()
        guard active else { throw CancellationError() }
        unconfirmedPhotos = previouslyUnconfirmed
        phase = .loaded
        if await persist() { await prunePhotos() }
    }

    private func withPhoto(_ data: Data?, for plant: Plant) async throws -> Plant {
        guard let data else { return plant }
        var result = plant
        do {
            let name = try await files.savePhoto(data)
            guard active else { throw CancellationError() }
            result.imageName = name
            // A transport failure can come after the server saves the name.
            unconfirmedPhotos.insert(name)
        } catch {
            if isCancellation(error) { throw CancellationError() }
            reportStorageError()
            throw AppError.storage
        }
        try checkActive()
        return result
    }

    private func persist() async -> Bool {
        guard active else { return false }
        revision += 1
        do {
            try await files.save(plants, revision: revision)
            return true
        } catch {
            if !isCancellation(error) { reportStorageError() }
            return false
        }
    }

    private func prunePhotos() async {
        guard active else { return }
        isPruning = true
        defer { isPruning = false }
        do {
            try await files.removePhotos(except: unconfirmedPhotos.union(plants.compactMap(\.imageName)))
        } catch {
            if !isCancellation(error) { reportStorageError() }
        }
    }

    private func reportStorageError() {
        guard active else { return }
        AppLog.persistence.error("Plant files could not be updated")
        localStorageFailed = true
    }

    private func current(_ request: UUID) -> Bool { active && generation == request }

    private func checkActive() throws {
        try Task.checkCancellation()
        guard active else { throw CancellationError() }
    }

    private func verify(_ dto: APIPlant, id: String? = nil) throws {
        guard dto.userId == userID, !dto.id.isEmpty, id == nil || dto.id == id else {
            AppLog.persistence.error("Inconsistent plant record")
            throw AppError.data
        }
    }

    private func index(for plant: Plant) throws -> Int {
        guard let index = plants.firstIndex(where: { $0.id == plant.id }) else { throw AppError.missing }
        return index
    }

    private func serverID(at index: Int) throws -> String {
        guard let id = plants[index].serverId else { throw AppError.data }
        return id
    }

    private static func byServerID(_ plants: [Plant]) -> [String: Plant] {
        plants.reduce(into: [:]) { index, plant in
            if let id = plant.serverId { index[id] = plant }
        }
    }
}
