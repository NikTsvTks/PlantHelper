import CryptoKit
import Foundation
import OSLog

enum APIDate {
    private static let fractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private static let standard = Date.ISO8601FormatStyle(includingFractionalSeconds: false)

    static func parse(_ value: String) throws -> Date {
        do {
            return try (value.contains(".") ? fractional : standard).parse(value)
        } catch {
            AppLog.persistence.error("Invalid server date")
            throw AppError.data
        }
    }
}

struct PlantAdapter {
    let namespace: String

    func plant(from dto: APIPlant, preserving existing: Plant? = nil) throws -> Plant {
        let added = try APIDate.parse(dto.dateAdded)
        let watered = try dto.lastWatered.map(APIDate.parse)
        var plant = Plant(
            id: existing?.id ?? stableID(for: dto.id),
            name: dto.name, species: dto.species, imageName: dto.imageName,
            wateringFrequency: .fromAPI(dto.wateringFrequency), notes: dto.notes, location: dto.location,
            dateAdded: added
        )
        plant.serverId = dto.id
        plant.isHealthy = dto.isHealthy
        plant.isWatered = dto.isWatered
        plant.lastWatered = watered ?? (dto.isWatered ? existing?.lastWatered : nil)
        return plant
    }

    private func stableID(for serverID: String) -> UUID {
        var bytes = Array(SHA256.hash(data: Data("\(namespace):\(serverID)".utf8)).prefix(16))
        bytes[6] = (bytes[6] & 15) | 128
        bytes[8] = (bytes[8] & 63) | 128
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    static func createRequest(_ plant: Plant) -> CreatePlantRequest {
        CreatePlantRequest(
            name: plant.name, species: plant.species, imageName: plant.imageName,
            wateringFrequency: plant.wateringFrequency.apiValue, notes: plant.notes.isEmpty ? nil : plant.notes,
            location: plant.location.isEmpty ? nil : plant.location, isHealthy: plant.isHealthy
        )
    }

    static func updateRequest(_ plant: Plant) -> UpdatePlantRequest {
        UpdatePlantRequest(
            name: plant.name, species: plant.species, imageName: plant.imageName,
            wateringFrequency: plant.wateringFrequency.apiValue, notes: plant.notes,
            isHealthy: plant.isHealthy, location: plant.location
        )
    }
}
