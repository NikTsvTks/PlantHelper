//
//  Plant.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

struct Plant: Identifiable, Codable {
    let id = UUID()
    var serverId: String? // ID растения на сервере
    var name: String
    var species: String
    var imageName: String?
    var dateAdded: Date
    var lastWatered: Date?
    var wateringFrequency: WateringFrequency
    var notes: String
    var isHealthy: Bool
    var isWatered: Bool
    var location: String
    
    init(name: String, species: String, imageName: String? = nil, wateringFrequency: WateringFrequency = .weekly, notes: String = "", location: String = "") {
        self.name = name
        self.species = species
        self.imageName = imageName
        self.dateAdded = Date()
        self.lastWatered = nil
        self.wateringFrequency = wateringFrequency
        self.notes = notes
        self.isHealthy = true
        self.isWatered = false
        self.location = location
    }
}

enum WateringFrequency: String, CaseIterable, Codable {
    case daily = "Ежедневно"
    case everyTwoDays = "Каждые 2 дня"
    case everyThreeDays = "Каждые 3 дня"
    case weekly = "Еженедельно"
    case biweekly = "Раз в две недели"
    case monthly = "Ежемесячно"
    
    var days: Int {
        switch self {
        case .daily: return 1
        case .everyTwoDays: return 2
        case .everyThreeDays: return 3
        case .weekly: return 7
        case .biweekly: return 14
        case .monthly: return 30
        }
    }
}

extension Plant {
    var needsWatering: Bool {
        // Если растение уже полито, не нужно поливать
        if isWatered {
            return false
        }
        
        // Если растение никогда не поливалось, нужно полить
        guard let lastWatered = lastWatered else { return true }
        
        // Проверяем, прошло ли достаточно времени с последнего полива
        let daysSinceLastWatering = Calendar.current.dateComponents([.day], from: lastWatered, to: Date()).day ?? 0
        return daysSinceLastWatering >= wateringFrequency.days
    }
    
    var daysUntilNextWatering: Int {
        guard let lastWatered = lastWatered else { return 0 }
        let daysSinceLastWatering = Calendar.current.dateComponents([.day], from: lastWatered, to: Date()).day ?? 0
        return max(0, wateringFrequency.days - daysSinceLastWatering)
    }
}
