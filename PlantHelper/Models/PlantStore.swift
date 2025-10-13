//
//  PlantStore.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation
import SwiftUI
import Combine

class PlantStore: ObservableObject {
    @Published var plants: [Plant] = []
    @Published var isOnline = false
    
    private let saveKey = "SavedPlants"
    private let apiService = APIService.shared
    
    init() {
        loadPlants()
        // Добавляем тестовые данные, если нет сохраненных растений
        if plants.isEmpty {
            addSamplePlants()
        }
    }
    
    private func addSamplePlants() {
        let samplePlants = [
            Plant(name: "Фикус Бенджамина", species: "Ficus benjamina", wateringFrequency: .weekly, notes: "Любит яркий рассеянный свет", location: "Гостиная"),
            Plant(name: "Монстера", species: "Monstera deliciosa", wateringFrequency: .everyThreeDays, notes: "Нужна опора для роста", location: "Спальня"),
            Plant(name: "Сансевиерия", species: "Sansevieria trifasciata", wateringFrequency: .biweekly, notes: "Очень неприхотливое растение", location: "Кухня"),
            Plant(name: "Спатифиллум", species: "Spathiphyllum wallisii", wateringFrequency: .weekly, notes: "Цветет белыми цветами", location: "Ванная"),
            Plant(name: "Алоэ", species: "Aloe vera", wateringFrequency: .biweekly, notes: "Лечебные свойства", location: "Балкон")
        ]
        
        for plant in samplePlants {
            plants.append(plant)
        }
        savePlants()
    }
    
    func addPlant(_ plant: Plant) {
        plants.append(plant)
        savePlants()
        
            // Синхронизация с API
            if isOnline {
                Task {
                    do {
                        try await addPlantToAPI(plant)
                    } catch {
                        print("Failed to add plant to API: \(error)")
                    }
                }
            }
    }
    
    func updatePlant(_ plant: Plant) {
        if let index = plants.firstIndex(where: { $0.id == plant.id }) {
            plants[index] = plant
            savePlants()
            
            // Синхронизация с API (только если растение существует на сервере)
            if isOnline {
                Task {
                    do {
                        try await updatePlantInAPI(plant)
                    } catch {
                        print("Failed to update plant on server: \(error)")
                        // Не создаем растение автоматически - просто логируем ошибку
                    }
                }
            }
        }
    }
    
    func deletePlant(_ plant: Plant) {
        print("🗑️ [PlantStore] Deleting plant: \(plant.name) (Local ID: \(plant.id), Server ID: \(plant.serverId ?? "none"))")
        plants.removeAll { $0.id == plant.id }
        savePlants()
        print("🗑️ [PlantStore] Plant deleted locally: \(plant.name)")
        
        // Синхронизация с API
        if isOnline {
            Task {
                await deletePlantFromAPI(plant)
            }
        }
    }
    
    func waterPlant(_ plant: Plant) {
        print("💧 [PlantStore] Watering plant: \(plant.name) (Local ID: \(plant.id), Server ID: \(plant.serverId ?? "none"))")
        var updatedPlant = plant
        updatedPlant.lastWatered = Date()
        updatedPlant.isWatered = true
        
        // Обновляем локально без синхронизации с API
        if let index = plants.firstIndex(where: { $0.id == plant.id }) {
            plants[index] = updatedPlant
            savePlants()
            print("💧 [PlantStore] Updated plant locally: \(updatedPlant.name)")
        }
        
        // Синхронизация с API (только если растение существует на сервере)
        if isOnline, let serverId = plant.serverId {
            Task {
                do {
                    let _ = try await apiService.waterPlant(id: serverId)
                    print("💧 [PlantStore] Successfully watered plant on server: \(plant.name) (Server ID: \(serverId))")
                } catch {
                    print("💧 [PlantStore] Failed to sync watering with API: \(error)")
                    // Не создаем растение автоматически - просто логируем ошибку
                }
            }
        } else if isOnline {
            print("💧 [PlantStore] Plant has no server ID, skipping API watering: \(plant.name)")
        }
    }
    
    // MARK: - API Integration
    
    func syncWithAPI() async {
        guard apiService.isAuthenticated else { return }
        
        do {
            let apiPlants = try await apiService.getPlants()
            let syncedPlants = PlantAdapter.fromAPI(apiPlants)
            
            await MainActor.run {
                // Объединяем локальные и серверные растения
                self.mergeWithServerPlants(syncedPlants)
                self.isOnline = true
                self.savePlants()
            }
        } catch {
            await MainActor.run {
                self.isOnline = false
            }
            print("Failed to sync with API: \(error)")
        }
    }
    
    private func mergeWithServerPlants(_ serverPlants: [Plant]) {
        print("🔄 [PlantStore] Merging with \(serverPlants.count) server plants")
        
        // Создаем словарь серверных растений по serverId
        let serverPlantsDict: [String: Plant] = Dictionary(uniqueKeysWithValues: serverPlants.compactMap { plant in
            guard let serverId = plant.serverId else { return nil }
            return (serverId, plant)
        })
        
        // Обновляем существующие растения с серверными данными
        for i in 0..<plants.count {
            if let serverId = plants[i].serverId,
               let serverPlant = serverPlantsDict[serverId] {
                print("🔄 [PlantStore] Updating plant from server: \(plants[i].name)")
                plants[i] = serverPlant
            }
        }
        
        // Добавляем новые растения с сервера, которых нет локально
        for serverPlant in serverPlants {
            if let serverId = serverPlant.serverId,
               !plants.contains(where: { $0.serverId == serverId }) {
                print("🔄 [PlantStore] Adding new plant from server: \(serverPlant.name)")
                plants.append(serverPlant)
            }
        }
        
        print("🔄 [PlantStore] Total plants after merge: \(plants.count)")
    }
    
    func addPlantToAPI(_ plant: Plant) async throws {
        guard apiService.isAuthenticated else { return }
        
        print("🌱 [PlantStore] Adding plant to API: \(plant.name) (Local ID: \(plant.id))")
        let request = PlantAdapter.toCreateRequest(plant)
        let apiPlant = try await apiService.createPlant(request)
        let syncedPlant = PlantAdapter.fromAPI(apiPlant)
        
        await MainActor.run {
            // Обновляем существующее растение или добавляем новое
            if let index = self.plants.firstIndex(where: { $0.id == plant.id }) {
                print("🌱 [PlantStore] Updating existing plant: \(plant.name) (Server ID: \(syncedPlant.serverId ?? "none"))")
                self.plants[index] = syncedPlant
            } else {
                print("🌱 [PlantStore] Adding new plant: \(plant.name) (Server ID: \(syncedPlant.serverId ?? "none"))")
                self.plants.append(syncedPlant)
            }
            self.savePlants()
        }
    }
    
    func updatePlantInAPI(_ plant: Plant) async throws {
        guard apiService.isAuthenticated else { return }
        guard let serverId = plant.serverId else {
            print("🌿 [PlantStore] Plant has no server ID, skipping API update: \(plant.name)")
            return
        }
        
        let request = PlantAdapter.toUpdateRequest(plant)
        let apiPlant = try await apiService.updatePlant(id: serverId, request)
        let syncedPlant = PlantAdapter.fromAPI(apiPlant)
        
        await MainActor.run {
            if let index = self.plants.firstIndex(where: { $0.id == plant.id }) {
                print("🌿 [PlantStore] Updated plant on server: \(plant.name) (Server ID: \(serverId))")
                self.plants[index] = syncedPlant
                self.savePlants()
            }
        }
    }
    
    func deletePlantFromAPI(_ plant: Plant) async {
        guard apiService.isAuthenticated else { return }
        guard let serverId = plant.serverId else {
            print("🗑️ [PlantStore] Plant has no server ID, skipping API deletion: \(plant.name)")
            return
        }
        
        do {
            try await apiService.deletePlant(id: serverId)
            print("🗑️ [PlantStore] Successfully deleted plant from server: \(plant.name) (Server ID: \(serverId))")
        } catch {
            // Если растение не найдено на сервере (404), это нормально - оно уже удалено
            if let apiError = error as? APIError, apiError.statusCode == 404 {
                print("🗑️ [PlantStore] Plant not found on server (already deleted): \(plant.name)")
            } else {
                print("🗑️ [PlantStore] Failed to delete plant from API: \(error)")
            }
        }
    }
    
    private func savePlants() {
        if let encoded = try? JSONEncoder().encode(plants) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadPlants() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([Plant].self, from: data) {
            plants = decoded
        }
    }
}
