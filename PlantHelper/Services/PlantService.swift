import Foundation

protocol PlantServiceProtocol: Sendable {
    func getPlants() async throws -> [APIPlant]
    func createPlant(_ plant: CreatePlantRequest) async throws -> APIPlant
    func updatePlant(id: String, _ plant: UpdatePlantRequest) async throws -> APIPlant
    func deletePlant(id: String) async throws
    func waterPlant(id: String) async throws -> APIPlant
}

struct PlantService: PlantServiceProtocol {
    let client: any HTTPClientProtocol

    func getPlants() async throws -> [APIPlant] {
        let response: PlantsResponse = try await client.send(Endpoint(["plants"]))
        guard response.success else { throw NetworkError.rejected }
        return response.data
    }

    func createPlant(_ plant: CreatePlantRequest) async throws -> APIPlant {
        let response: CreatePlantResponse = try await client.send(Endpoint(["plants"], .post), body: plant)
        guard response.success else { throw NetworkError.rejected }
        return response.data
    }

    func updatePlant(id: String, _ plant: UpdatePlantRequest) async throws -> APIPlant {
        try await client.send(Endpoint(["plants", id], .put), body: plant)
    }

    func deletePlant(id: String) async throws {
        _ = try await client.execute(Endpoint(["plants", id], .delete), body: nil, token: nil)
    }

    func waterPlant(id: String) async throws -> APIPlant {
        let response: WaterPlantResponse = try await client.send(
            Endpoint(["plants", id, "water"], .post), body: EmptyRequest()
        )
        guard response.success else { throw NetworkError.rejected }
        return response.data
    }
}

private struct EmptyRequest: Encodable {}
