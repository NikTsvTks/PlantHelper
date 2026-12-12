//
//  PlantViewModel.swift
//  PlantHelper
//
//  Created by Никита Цветков on 13/10/2025.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class PlantViewModel: ObservableObject {
    @Published var plants: [Plant] = []
    @Published var isLoading = false
    
    private let apiService: APIServiceProtocol
    private let plantAdapter: PlantAdapterProtocol
    private let errorHandler: ErrorHandler
    
    init(apiService: APIServiceProtocol? = nil, plantAdapter: PlantAdapterProtocol? = nil, errorHandler: ErrorHandler? = nil) {
        self.apiService = apiService ?? APIService.shared
        self.plantAdapter = plantAdapter ?? PlantAdapter()
        self.errorHandler = errorHandler ?? ErrorHandler()
    }
    
    // MARK: - Plant Management
    
    func loadPlants() async {
        isLoading = true
        
        do {
            let apiPlants = try await apiService.getPlants()
            plants = plantAdapter.fromAPI(apiPlants)
            savePlants()
        } catch {
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    func addPlant(_ plant: Plant) async {
        do {
            let createRequest = plantAdapter.toCreateRequest(plant)
            let apiPlant = try await apiService.createPlant(createRequest)
            let newPlant = plantAdapter.fromAPI(apiPlant)
            
            plants.append(newPlant)
            savePlants()
        } catch {
            errorHandler.handle(error)
        }
    }
    
    func updatePlant(_ plant: Plant) async {
        do {
            guard let serverId = plant.serverId else {
                throw PlantError.noServerId
            }
            
            let updateRequest = plantAdapter.toUpdateRequest(plant)
            let apiPlant = try await apiService.updatePlant(id: serverId, updateRequest)
            let updatedPlant = plantAdapter.fromAPI(apiPlant)
            
            if let index = plants.firstIndex(where: { $0.id == plant.id }) {
                plants[index] = updatedPlant
                savePlants()
            }
        } catch {
            errorHandler.handle(error)
        }
    }
    
    func deletePlant(_ plant: Plant) async {
        do {
            guard let serverId = plant.serverId else {
                throw PlantError.noServerId
            }
            
            try await apiService.deletePlant(id: serverId)
            plants.removeAll { $0.id == plant.id }
            savePlants()
        } catch {
            errorHandler.handle(error)
        }
    }
    
    func waterPlant(_ plant: Plant) async {
        do {
            guard let serverId = plant.serverId else {
                throw PlantError.noServerId
            }
            
            let apiPlant = try await apiService.waterPlant(id: serverId)
            
            if let index = plants.firstIndex(where: { $0.id == plant.id }) {
                let updatedPlant = plantAdapter.updateFromAPI(plants[index], with: apiPlant)
                plants[index] = updatedPlant
                savePlants()
            }
        } catch {
            errorHandler.handle(error)
        }
    }
    
    // MARK: - Computed Properties
    
    var plantsNeedingWater: [Plant] {
        plants.filter { $0.needsWatering }
    }
    
    var healthyPlants: [Plant] {
        plants.filter { $0.isHealthy }
    }
    
    var totalPlants: Int {
        plants.count
    }
    
    // MARK: - Private Methods
    
    private func savePlants() {
        // Сохранение в UserDefaults (можно заменить на Core Data)
        if let encoded = try? JSONEncoder().encode(plants) {
            UserDefaults.standard.set(encoded, forKey: "saved_plants")
        }
    }
    
    private func loadPlantsFromStorage() {
        if let data = UserDefaults.standard.data(forKey: "saved_plants"),
           let decoded = try? JSONDecoder().decode([Plant].self, from: data) {
            plants = decoded
        }
    }
    
}

// MARK: - Plant Errors

enum PlantError: LocalizedError {
    case noServerId
    case invalidPlant
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .noServerId:
            return "Растение не синхронизировано с сервером"
        case .invalidPlant:
            return "Некорректные данные растения"
        case .networkError:
            return "Ошибка сети"
        }
    }
}

// MARK: - Plant Adapter Protocol

protocol PlantAdapterProtocol {
    func fromAPI(_ apiPlant: APIPlant) -> Plant
    func fromAPI(_ apiPlants: [APIPlant]) -> [Plant]
    func updateFromAPI(_ existingPlant: Plant, with apiPlant: APIPlant) -> Plant
    func toCreateRequest(_ plant: Plant) -> CreatePlantRequest
    func toUpdateRequest(_ plant: Plant) -> UpdatePlantRequest
}
