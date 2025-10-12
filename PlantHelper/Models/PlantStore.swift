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
    
    private let saveKey = "SavedPlants"
    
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
    }
    
    func updatePlant(_ plant: Plant) {
        if let index = plants.firstIndex(where: { $0.id == plant.id }) {
            plants[index] = plant
            savePlants()
        }
    }
    
    func deletePlant(_ plant: Plant) {
        plants.removeAll { $0.id == plant.id }
        savePlants()
    }
    
    func waterPlant(_ plant: Plant) {
        var updatedPlant = plant
        updatedPlant.lastWatered = Date()
        updatePlant(updatedPlant)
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
