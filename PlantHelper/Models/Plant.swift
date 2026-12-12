//
//  Plant.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

struct Plant: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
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
    
    init(
        id: UUID = UUID(), name: String, species: String, imageName: String? = nil,
        wateringFrequency: WateringFrequency = .weekly, notes: String = "", location: String = "",
        dateAdded: Date = .now
    ) {
        self.id = id
        self.name = name
        self.species = species
        self.imageName = imageName
        self.dateAdded = dateAdded
        self.lastWatered = nil
        self.wateringFrequency = wateringFrequency
        self.notes = notes
        self.isHealthy = true
        self.isWatered = false
        self.location = location
    }
}

enum WateringFrequency: String, CaseIterable, Codable, Sendable {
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
    var needsWatering: Bool { daysUntilNextWatering == 0 }

    var daysUntilNextWatering: Int {
        daysUntilNextWatering(on: .now, calendar: .current)
    }

    func daysUntilNextWatering(on date: Date, calendar: Calendar) -> Int {
        guard let lastWatered else { return 0 }
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: lastWatered), to: calendar.startOfDay(for: date)
        ).day ?? 0
        return max(0, wateringFrequency.days - max(0, days))
    }

    func nextWateringDate(relativeTo date: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: date)
        guard let lastWatered else { return today }
        return calendar.date(byAdding: .day, value: wateringFrequency.days, to: calendar.startOfDay(for: lastWatered))
    }

    func isWateringScheduled(on date: Date, today: Date, calendar: Calendar) -> Bool {
        guard let due = nextWateringDate(relativeTo: today, calendar: calendar) else { return false }
        return calendar.startOfDay(for: date) >= max(due, calendar.startOfDay(for: today))
    }
}
