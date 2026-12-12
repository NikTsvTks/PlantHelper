import Foundation
@testable import PlantHelper

actor MemoryPlantFiles: PlantFilesProtocol {
    var plants: [Plant] = []
    var photos: [String: Data] = [:]
    var cleared = false
    private var revision = 0

    func load() throws -> [Plant] { plants }
    func save(_ plants: [Plant], revision: Int) throws {
        guard revision > self.revision else { return }
        self.revision = revision
        self.plants = plants
    }
    func savePhoto(_ data: Data) throws -> String {
        let name = UUID().uuidString + ".jpg"
        photos[name] = data
        return name
    }
    func photo(named name: String) throws -> Data? { photos[name] }
    func importPhoto(named name: String) throws {}
    func removePhotos(except names: Set<String>) throws { photos = photos.filter { names.contains($0.key) } }
    func clear() throws {
        plants = []
        photos = [:]
        cleared = true
    }
}

actor Gate<Value: Sendable> {
    private var calls: [Int] = []
    private var pending: [Int: CheckedContinuation<Value, Error>] = [:]
    private var observer: CheckedContinuation<Int, Never>?
    private var sequence = 0

    func wait() async throws -> Value {
        try await withCheckedThrowingContinuation { continuation in
            sequence += 1
            let call = sequence
            pending[call] = continuation
            if let observer {
                self.observer = nil
                observer.resume(returning: call)
            } else {
                calls.append(call)
            }
        }
    }

    func nextCall() async -> Int {
        if !calls.isEmpty { return calls.removeFirst() }
        return await withCheckedContinuation { observer = $0 }
    }

    func complete(_ call: Int, with result: Value) {
        pending.removeValue(forKey: call)?.resume(returning: result)
    }
}

func makeDTO(
    id: String = "fern", owner: String = "owner", name: String = "Папоротник",
    date: String = "2024-03-09T15:00:00Z", lastWatered: String? = nil, image: String? = nil
) -> APIPlant {
    APIPlant(
        id: id, userId: owner, name: name, species: "Nephrolepis", imageName: image, imageUrl: nil,
        dateAdded: date, lastWatered: lastWatered, wateringFrequency: "weekly", wateringFrequencyDays: 7,
        notes: "", isHealthy: true, isWatered: lastWatered != nil, location: "",
        createdAt: date, updatedAt: date, deletedAt: nil
    )
}

struct ClosureClient: HTTPClientProtocol {
    let closure: @Sendable (Endpoint, String?) async throws -> Data
    func execute(_ endpoint: Endpoint, body: Data?, token: String?) async throws -> Data {
        try await closure(endpoint, token)
    }
}
