//
//  PlantAdapter.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

class PlantAdapter: PlantAdapterProtocol {
    
    // MARK: - API to Local
    
    func fromAPI(_ apiPlant: APIPlant) -> Plant {
        let dateFormatter = ISO8601DateFormatter()
        
        var plant = Plant(
            name: apiPlant.name,
            species: apiPlant.species,
            imageName: apiPlant.imageName,
            wateringFrequency: WateringFrequency.fromAPI(apiPlant.wateringFrequency),
            notes: apiPlant.notes,
            location: apiPlant.location
        )
        
        // Устанавливаем дополнительные свойства
        plant.serverId = apiPlant.id // Сохраняем серверный ID
        plant.dateAdded = dateFormatter.date(from: apiPlant.dateAdded) ?? Date()
        
        // Отладочная информация для lastWatered
        if let lastWateredString = apiPlant.lastWatered {
            print("🌱 [PlantAdapter] Converting lastWatered from API: '\(lastWateredString)'")
            if let lastWateredDate = dateFormatter.date(from: lastWateredString) {
                plant.lastWatered = lastWateredDate
                print("🌱 [PlantAdapter] Successfully converted to date: \(lastWateredDate)")
            } else {
                print("🌱 [PlantAdapter] Failed to convert lastWatered string to date")
                plant.lastWatered = nil
            }
        } else {
            print("🌱 [PlantAdapter] lastWatered is nil from API")
            plant.lastWatered = nil
        }
        
        plant.isHealthy = apiPlant.isHealthy
        plant.isWatered = apiPlant.isWatered
        
        return plant
    }
    
    func fromAPI(_ apiPlants: [APIPlant]) -> [Plant] {
        return apiPlants.map { fromAPI($0) }
    }
    
    // MARK: - Local to API
    
    
    static func toUpdateRequest(_ plant: Plant) -> UpdatePlantRequest {
        return UpdatePlantRequest(
            name: plant.name,
            species: plant.species,
            imageName: plant.imageName,
            wateringFrequency: plant.wateringFrequency.apiValue,
            notes: plant.notes.isEmpty ? nil : plant.notes,
            isHealthy: plant.isHealthy,
            location: plant.location.isEmpty ? nil : plant.location
        )
    }
    
    // MARK: - Local to API Request
    
    func toCreateRequest(_ plant: Plant) -> CreatePlantRequest {
        return CreatePlantRequest(
            name: plant.name,
            species: plant.species,
            imageName: plant.imageName,
            wateringFrequency: plant.wateringFrequency.apiValue,
            notes: plant.notes.isEmpty ? nil : plant.notes,
            location: plant.location.isEmpty ? nil : plant.location,
            isHealthy: plant.isHealthy
        )
    }
    
    func toUpdateRequest(_ plant: Plant) -> UpdatePlantRequest {
        return UpdatePlantRequest(
            name: plant.name,
            species: plant.species,
            imageName: plant.imageName,
            wateringFrequency: plant.wateringFrequency.apiValue,
            notes: plant.notes.isEmpty ? nil : plant.notes,
            isHealthy: plant.isHealthy,
            location: plant.location.isEmpty ? nil : plant.location
        )
    }
}

