//
//  PlantAdapter.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

class PlantAdapter: PlantAdapterProtocol {
    
    // MARK: - API to Local
    
    // Парсинг даты с поддержкой разных форматов
    private func parseDate(from string: String) -> Date? {
        // Пробуем ISO8601 с миллисекундами
        let iso8601WithFractional = ISO8601DateFormatter()
        iso8601WithFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso8601WithFractional.date(from: string) {
            return date
        }
        
        // Пробуем ISO8601 без миллисекунд
        let iso8601Standard = ISO8601DateFormatter()
        iso8601Standard.formatOptions = [.withInternetDateTime]
        if let date = iso8601Standard.date(from: string) {
            return date
        }
        
        // Пробуем стандартный DateFormatter с миллисекундами
        let formatterWithMS = DateFormatter()
        formatterWithMS.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        formatterWithMS.timeZone = TimeZone(secondsFromGMT: 0)
        formatterWithMS.locale = Locale(identifier: "en_US_POSIX")
        if let date = formatterWithMS.date(from: string) {
            return date
        }
        
        // Пробуем стандартный DateFormatter без миллисекунд
        let formatterStandard = DateFormatter()
        formatterStandard.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        formatterStandard.timeZone = TimeZone(secondsFromGMT: 0)
        formatterStandard.locale = Locale(identifier: "en_US_POSIX")
        if let date = formatterStandard.date(from: string) {
            return date
        }
        
        return nil
    }
    
    func fromAPI(_ apiPlant: APIPlant) -> Plant {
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
        plant.dateAdded = parseDate(from: apiPlant.dateAdded) ?? Date()
        
        // Отладочная информация для lastWatered
        if let lastWateredString = apiPlant.lastWatered {
            print("🌱 [PlantAdapter] Converting lastWatered from API: '\(lastWateredString)'")
            if let lastWateredDate = parseDate(from: lastWateredString) {
                plant.lastWatered = lastWateredDate
                print("🌱 [PlantAdapter] Successfully converted to date: \(lastWateredDate)")
            } else {
                print("❌ [PlantAdapter] Failed to convert lastWatered string to date: '\(lastWateredString)'")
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
    
    // Обновление существующего растения данными с сервера
    func updateFromAPI(_ existingPlant: Plant, with apiPlant: APIPlant) -> Plant {
        print("🔄 [PlantAdapter] Updating plant: \(existingPlant.name)")
        print("🔄 [PlantAdapter] Before update - lastWatered: \(existingPlant.lastWatered?.description ?? "nil"), isWatered: \(existingPlant.isWatered)")
        
        var updatedPlant = existingPlant // Сохраняем существующий объект с тем же ID
        
        // Обновляем все поля данными с сервера
        updatedPlant.serverId = apiPlant.id
        updatedPlant.name = apiPlant.name
        updatedPlant.species = apiPlant.species
        updatedPlant.imageName = apiPlant.imageName
        updatedPlant.dateAdded = parseDate(from: apiPlant.dateAdded) ?? existingPlant.dateAdded
        updatedPlant.wateringFrequency = WateringFrequency.fromAPI(apiPlant.wateringFrequency)
        updatedPlant.notes = apiPlant.notes
        updatedPlant.isHealthy = apiPlant.isHealthy
        updatedPlant.isWatered = apiPlant.isWatered
        updatedPlant.location = apiPlant.location
        
        // Отладочная информация для lastWatered
        if let lastWateredString = apiPlant.lastWatered {
            print("🌱 [PlantAdapter] Updating lastWatered from API: '\(lastWateredString)'")
            if let lastWateredDate = parseDate(from: lastWateredString) {
                updatedPlant.lastWatered = lastWateredDate
                print("✅ [PlantAdapter] Successfully updated lastWatered to: \(lastWateredDate)")
            } else {
                print("❌ [PlantAdapter] Failed to convert lastWatered string to date: '\(lastWateredString)'")
                print("❌ [PlantAdapter] Trying to parse with different formats...")
                // Пробуем еще раз с более подробным логированием
                if let date = parseDate(from: lastWateredString) {
                    updatedPlant.lastWatered = date
                    print("✅ [PlantAdapter] Successfully parsed on second attempt: \(date)")
                } else {
                    print("❌ [PlantAdapter] All parsing attempts failed. Keeping existing value.")
                    // Оставляем старое значение, если не удалось распарсить
                }
            }
        } else {
            print("⚠️ [PlantAdapter] lastWatered is nil from API")
            // Если сервер вернул nil, но растение было полито (isWatered = true), 
            // это может быть ошибка на сервере - оставляем старое значение
            if apiPlant.isWatered {
                print("⚠️ [PlantAdapter] Plant is marked as watered but lastWatered is nil - keeping existing value")
            } else {
                updatedPlant.lastWatered = nil
            }
        }
        
        print("🔄 [PlantAdapter] After update - lastWatered: \(updatedPlant.lastWatered?.description ?? "nil"), isWatered: \(updatedPlant.isWatered)")
        
        return updatedPlant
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

