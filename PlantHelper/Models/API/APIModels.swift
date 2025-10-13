//
//  APIModels.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

// MARK: - API Response Models

struct APIUser: Codable {
    let id: String
    let email: String
}

struct APIPlant: Codable {
    let id: String
    let userId: String
    let name: String
    let species: String
    let imageName: String?
    let imageUrl: String?
    let dateAdded: String
    let lastWatered: String?
    let wateringFrequency: String
    let wateringFrequencyDays: Int
    let notes: String
    let isHealthy: Bool
    let isWatered: Bool
    let location: String
    let createdAt: String
    let updatedAt: String
    let deletedAt: String?
}

struct AuthResponse: Codable {
    let success: Bool
    let message: String
    let data: AuthData
}

struct AuthData: Codable {
    let token: String
    let user: APIUser
}

struct PlantsResponse: Codable {
    let success: Bool
    let data: [APIPlant]
    let count: Int
}

struct CreatePlantResponse: Codable {
    let success: Bool
    let message: String
    let data: APIPlant
}

struct WaterPlantResponse: Codable {
    let success: Bool
    let message: String
    let data: APIPlant
}

struct CreatePlantRequest: Codable {
    let name: String
    let species: String
    let imageName: String?
    let wateringFrequency: String
    let notes: String?
    let location: String?
}

struct UpdatePlantRequest: Codable {
    let name: String?
    let species: String?
    let imageName: String?
    let wateringFrequency: String?
    let notes: String?
    let isHealthy: Bool?
    let location: String?
}

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct RegisterRequest: Codable {
    let email: String
    let password: String
}

// MARK: - API Error Models

struct APIError: Codable, Error {
    let message: String
    let statusCode: Int?
}

// MARK: - API Configuration

struct APIConfig {
    static let baseURL = "http://192.168.5.122:3000"
    static let authTokenKey = "auth_token"
    static let userKey = "current_user"
}

// MARK: - Watering Frequency Mapping

extension WateringFrequency {
    var apiValue: String {
        switch self {
        case .daily:
            return "daily"
        case .everyTwoDays:
            return "everyTwoDays"
        case .everyThreeDays:
            return "everyThreeDays"
        case .weekly:
            return "weekly"
        case .biweekly:
            return "biweekly"
        case .monthly:
            return "monthly"
        }
    }
    
    static func fromAPI(_ apiValue: String) -> WateringFrequency {
        switch apiValue {
        case "daily":
            return .daily
        case "everyTwoDays":
            return .everyTwoDays
        case "everyThreeDays":
            return .everyThreeDays
        case "weekly":
            return .weekly
        case "biweekly":
            return .biweekly
        case "monthly":
            return .monthly
        default:
            return .weekly
        }
    }
}
