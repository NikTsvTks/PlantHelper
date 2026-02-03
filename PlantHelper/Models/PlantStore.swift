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
        // Приложение теперь работает только с серверными данными
        // Локальные данные загружаются только для офлайн режима
    }
    
    func addPlant(_ plant: Plant) async throws {
        // Добавляем только на сервер
        try await addPlantToAPI(plant)
        // addPlantToAPI уже обновляет локальный массив, поэтому дополнительное добавление не нужно
    }
    
    func updatePlant(_ plant: Plant) async throws {
        // Обновляем только на сервере
        try await updatePlantInAPI(plant)
        // updatePlantInAPI уже обновляет локальный массив, поэтому дополнительное обновление не нужно
    }
    
    func deletePlant(_ plant: Plant) async throws {
        print("🗑️ [PlantStore] Deleting plant: \(plant.name) (Local ID: \(plant.id), Server ID: \(plant.serverId ?? "none"))")
        
        // Удаляем только с сервера
        try await deletePlantFromAPI(plant)
        // Если успешно удалено с сервера, удаляем локально
        await MainActor.run {
            self.plants.removeAll { $0.id == plant.id }
            self.savePlants()
            print("🗑️ [PlantStore] Plant deleted from server and locally: \(plant.name)")
        }
    }
    
    func waterPlant(_ plant: Plant) async throws {
        print("💧 [PlantStore] Watering plant: \(plant.name) (Local ID: \(plant.id), Server ID: \(plant.serverId ?? "none"))")
        
        // Поливаем только на сервере
        let updatedAPIPlant = try await apiService.waterPlant(id: plant.serverId ?? "")
        print("💧 [PlantStore] Received from server - lastWatered: '\(updatedAPIPlant.lastWatered ?? "nil")', isWatered: \(updatedAPIPlant.isWatered)")
        
        // Обновляем локально с данными с сервера, сохраняя существующий ID
        await MainActor.run {
            if let index = self.plants.firstIndex(where: { $0.id == plant.id }) {
                let plantAdapter = PlantAdapter()
                let updatedPlant = plantAdapter.updateFromAPI(self.plants[index], with: updatedAPIPlant)
                self.plants[index] = updatedPlant
                self.savePlants()
                print("💧 [PlantStore] Successfully watered plant on server and locally: \(plant.name)")
                print("💧 [PlantStore] Updated plant - lastWatered: \(updatedPlant.lastWatered?.description ?? "nil"), isWatered: \(updatedPlant.isWatered)")
            } else {
                print("❌ [PlantStore] Plant not found in local array for update")
            }
        }
    }
    
    // MARK: - API Integration
    
    func syncWithAPI() async {
        guard apiService.isAuthenticated else { return }
        
        do {
            let apiPlants = try await apiService.getPlants()
            let adapter = PlantAdapter()
            let existingByServerId = Dictionary(
                uniqueKeysWithValues: plants.compactMap { plant -> (String, Plant)? in
                    guard let serverId = plant.serverId else { return nil }
                    return (serverId, plant)
                }
            )
            let syncedPlants = apiPlants.map { apiPlant in
                if let existing = existingByServerId[apiPlant.id] {
                    return adapter.updateFromAPI(existing, with: apiPlant)
                }
                return adapter.fromAPI(apiPlant)
            }
            
            await MainActor.run {
                // Полностью заменяем локальные данные серверными
                self.plants = syncedPlants
                self.isOnline = true
                self.savePlants()
                print("🔄 [PlantStore] Synced \(syncedPlants.count) plants from server")
            }
        } catch {
            await MainActor.run {
                self.isOnline = false
            }
            print("Failed to sync with API: \(error)")
        }
    }
    
    
    func addPlantToAPI(_ plant: Plant) async throws {
        guard apiService.isAuthenticated else {
            throw APIError(message: "Not authenticated", statusCode: 401)
        }
        
        print("🌱 [PlantStore] Adding plant to API: \(plant.name) (Local ID: \(plant.id))")
        let request = PlantAdapter().toCreateRequest(plant)
        let apiPlant = try await apiService.createPlant(request)
        let syncedPlant = PlantAdapter().fromAPI(apiPlant)
        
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
        guard apiService.isAuthenticated else {
            throw APIError(message: "Not authenticated", statusCode: 401)
        }
        guard let serverId = plant.serverId else {
            print("🌿 [PlantStore] Plant has no server ID, skipping API update: \(plant.name)")
            return
        }
        
        let request = PlantAdapter.toUpdateRequest(plant)
        let apiPlant = try await apiService.updatePlant(id: serverId, request)
        let syncedPlant = PlantAdapter().fromAPI(apiPlant)
        
        await MainActor.run {
            if let index = self.plants.firstIndex(where: { $0.id == plant.id }) {
                print("🌿 [PlantStore] Updated plant on server: \(plant.name) (Server ID: \(serverId))")
                self.plants[index] = syncedPlant
                self.savePlants()
            }
        }
    }
    
    func deletePlantFromAPI(_ plant: Plant) async throws {
        guard apiService.isAuthenticated else { 
            throw APIError(message: "Not authenticated", statusCode: 401)
        }
        guard let serverId = plant.serverId else {
            throw APIError(message: "Plant has no server ID", statusCode: 400)
        }
        
        try await apiService.deletePlant(id: serverId)
        print("🗑️ [PlantStore] Successfully deleted plant from server: \(plant.name) (Server ID: \(serverId))")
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
