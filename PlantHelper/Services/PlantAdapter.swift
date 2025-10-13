//
//  PlantAdapter.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

class PlantAdapter {
    
    // MARK: - API to Local
    
    static func fromAPI(_ apiPlant: APIPlant) -> Plant {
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
        plant.lastWatered = apiPlant.lastWatered != nil ? dateFormatter.date(from: apiPlant.lastWatered!) : nil
        plant.isHealthy = apiPlant.isHealthy
        plant.isWatered = apiPlant.isWatered
        
        return plant
    }
    
    static func fromAPI(_ apiPlants: [APIPlant]) -> [Plant] {
        return apiPlants.map { fromAPI($0) }
    }
    
    // MARK: - Local to API
    
    static func toCreateRequest(_ plant: Plant) -> CreatePlantRequest {
        return CreatePlantRequest(
            name: plant.name,
            species: plant.species,
            imageName: plant.imageName,
            wateringFrequency: plant.wateringFrequency.apiValue,
            notes: plant.notes.isEmpty ? nil : plant.notes,
            location: plant.location.isEmpty ? nil : plant.location
        )
    }
    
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
}

