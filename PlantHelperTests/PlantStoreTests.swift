import Foundation
import Testing
@testable import PlantHelper

@MainActor
struct PlantStoreTests {
    @Test func refreshCreateUpdateWaterDeleteAndPhotoCleanup() async throws {
        let files = MemoryPlantFiles()
        let service = PlantStub()
        let store = makeStore(service, files: files)
        await store.refresh()
        #expect(store.phase == .loaded)
        let initial = try #require(store.plants.first)
        await store.refresh()
        #expect(store.plants.first?.id == initial.id)

        try await store.addPlant(Plant(name: "Алоэ", species: "Aloe"), photo: Data([1]))
        var aloe = try #require(store.plants.first { $0.name == "Алоэ" })
        let id = aloe.id
        let oldPhoto = try #require(aloe.imageName)
        aloe.name = "Алоэ вера"
        try await store.updatePlant(aloe, photo: Data([2]))
        let edited = try #require(store.plants.first { $0.id == id })
        #expect(edited.name == "Алоэ вера")
        #expect(try await files.photo(named: oldPhoto) == nil)

        try await store.waterPlant(edited)
        let watered = try #require(store.plants.first { $0.id == id })
        #expect(watered.lastWatered == (try APIDate.parse("2024-03-10T12:00:00Z")))
        try await store.deletePlant(watered)
        #expect(store.plants == [initial])
        #expect(await files.plants == [initial])
        #expect(await files.photos.isEmpty)
    }

    @Test func photoSurvivesUncertainCreateUntilAnAuthoritativeRefresh() async throws {
        let files = MemoryPlantFiles()
        let service = PlantStub()
        let store = makeStore(service, files: files)
        await store.refresh()
        await service.failNextCreateAfterCommit()
        await #expect(throws: NetworkError.transport(.timedOut)) {
            try await store.addPlant(Plant(name: "Алоэ", species: "Aloe"), photo: Data([1]))
        }
        let plant = try #require(store.plants.first)
        try await store.waterPlant(plant)
        #expect(await files.photos.count == 1)
        await store.refresh()
        let recovered = try #require(store.plants.first { $0.name == "Алоэ" })
        let photo = try #require(recovered.imageName)
        #expect(try await files.photo(named: photo) == Data([1]))
    }

    @Test func keepsCachedStateWhenRefreshFails() async throws {
        let files = MemoryPlantFiles()
        let service = PlantStub()
        let first = makeStore(service, files: files)
        await first.refresh()
        await service.failReads()
        let reopened = makeStore(service, files: files)
        await reopened.refresh()
        #expect(reopened.phase == .failed(.network("Нет подключения к интернету.")))
        #expect(reopened.plants == first.plants)
    }

    @Test func newerRefreshWinsAndCancellationNeverOverwritesIt() async {
        let gate = Gate<[APIPlant]>()
        let store = makeStore(PlantStub(readGate: gate))
        let first = Task { await store.refresh() }
        let firstID = await gate.nextCall()
        #expect(store.phase == .loading)

        let second = Task { await store.refresh() }
        let secondID = await gate.nextCall()
        await gate.complete(secondID, with: [makeDTO(name: "Новые данные")])
        await second.value
        await gate.complete(firstID, with: [makeDTO(name: "Устаревшие данные")])
        await first.value
        #expect(store.plants.first?.name == "Новые данные")

        let cancelled = Task { await store.refresh() }
        let cancelledID = await gate.nextCall()
        cancelled.cancel()
        await gate.complete(cancelledID, with: [makeDTO(name: "Отменённые данные")])
        await cancelled.value
        #expect(store.plants.first?.name == "Новые данные")
        #expect(store.phase == .loaded)
    }

    @Test func foreignOrCorruptPayloadDoesNotEnterCache() async {
        let gate = Gate<[APIPlant]>()
        let files = MemoryPlantFiles()
        let store = makeStore(PlantStub(readGate: gate), files: files)
        let load = Task { await store.refresh() }
        let id = await gate.nextCall()
        await gate.complete(id, with: [makeDTO(owner: "other")])
        await load.value
        #expect(store.phase == .failed(.data))
        #expect(store.plants.isEmpty)
        #expect(await files.plants.isEmpty)
    }

    @Test func mappingKeepsLegacyIdentityOnlyForMatchingServerRecord() async throws {
        let dto = makeDTO()
        let adapter = PlantAdapter(namespace: "same-account")
        let first = try adapter.plant(from: dto)
        let second = try adapter.plant(from: dto)
        #expect(first.id == second.id)

        var legacy = Plant(name: "Старые сведения", species: "Nephrolepis")
        legacy.serverId = dto.id
        let store = PlantStore(
            service: PlantStub(), files: MemoryPlantFiles(), userID: "owner",
            namespace: "same-account", legacyPlants: [legacy]
        )
        await store.refresh()
        #expect(store.plants.first?.id == legacy.id)
        #expect(store.plants.first?.name == dto.name)
    }

    private func makeStore(_ service: PlantStub, files: MemoryPlantFiles = MemoryPlantFiles()) -> PlantStore {
        PlantStore(service: service, files: files, userID: "owner", namespace: "test")
    }
}

private actor PlantStub: PlantServiceProtocol {
    private var records = [makeDTO()]
    private let readGate: Gate<[APIPlant]>?
    private var fails = false
    private var ambiguousCreate = false

    init(readGate: Gate<[APIPlant]>? = nil) { self.readGate = readGate }
    func failReads() { fails = true }
    func failNextCreateAfterCommit() { ambiguousCreate = true }

    func getPlants() async throws -> [APIPlant] {
        if let readGate { return try await readGate.wait() }
        if fails { throw NetworkError.transport(.notConnectedToInternet) }
        return records
    }

    func createPlant(_ plant: CreatePlantRequest) throws -> APIPlant {
        let new = makeDTO(id: "new", name: plant.name, image: plant.imageName)
        records.append(new)
        if ambiguousCreate {
            ambiguousCreate = false
            throw NetworkError.transport(.timedOut)
        }
        return new
    }

    func updatePlant(id: String, _ plant: UpdatePlantRequest) throws -> APIPlant {
        let index = try index(for: id)
        let new = makeDTO(id: id, name: plant.name ?? records[index].name, image: plant.imageName)
        records[index] = new
        return new
    }

    func waterPlant(id: String) throws -> APIPlant {
        let index = try index(for: id)
        let old = records[index]
        let new = makeDTO(id: id, name: old.name, lastWatered: "2024-03-10T12:00:00Z", image: old.imageName)
        records[index] = new
        return new
    }

    func deletePlant(id: String) throws { records.remove(at: try index(for: id)) }

    private func index(for id: String) throws -> Int {
        guard let index = records.firstIndex(where: { $0.id == id }) else { throw NetworkError.http(404) }
        return index
    }
}
