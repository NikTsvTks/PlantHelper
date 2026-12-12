//
//  APIModels.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation

// MARK: - API Response Models

struct APIUser: Codable, Equatable, Sendable {
    let id: String
    let email: String
}

struct APIPlant: Codable, Sendable {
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

struct AuthResponse: Codable, Sendable {
    let success: Bool
    let message: String
    let data: AuthData
}

struct AuthData: Codable, Sendable {
    let token: String
    let user: APIUser
}

struct PlantsResponse: Codable, Sendable {
    let success: Bool
    let data: [APIPlant]
    let count: Int
}

struct CreatePlantResponse: Codable, Sendable {
    let success: Bool
    let message: String
    let data: APIPlant
}

struct WaterPlantResponse: Codable, Sendable {
    let success: Bool
    let message: String
    let data: APIPlant
}

struct CreatePlantRequest: Codable, Sendable {
    let name: String
    let species: String
    let imageName: String?
    let wateringFrequency: String
    let notes: String?
    let location: String?
    let isHealthy: Bool?
}

struct UpdatePlantRequest: Codable, Sendable {
    let name: String?
    let species: String?
    let imageName: String?
    let wateringFrequency: String?
    let notes: String?
    let isHealthy: Bool?
    let location: String?
}

struct LoginRequest: Codable, Sendable {
    let email: String
    let password: String
}

struct RegisterRequest: Codable, Sendable {
    let email: String
    let password: String
}

struct ForgotPasswordRequest: Codable, Sendable {
    let email: String
}

struct ForgotPasswordResponse: Codable, Sendable {
    let success: Bool
    let token: String
    let expiresAt: String
}

struct ResetPasswordRequest: Codable, Sendable {
    let token: String
    let password: String
}

struct SimpleAPIResponse: Codable, Sendable {
    let success: Bool
    let message: String
}

// MARK: - AI Models

struct AIPlantAdviceRequest: Codable, Sendable {
    let plantName: String
    let species: String
    let wateringFrequency: String
    let location: String
    let question: String
}

struct AIGeneralAdviceRequest: Codable, Sendable {
    let topic: String
    let question: String
}

struct AIAdviceResponse: Codable, Sendable {
    let success: Bool
    let message: String
    let data: AIAdviceData
}

struct AIAdviceData: Codable, Sendable {
    let topic: String?
    let plantName: String?
    let advice: String
    let tips: [String]
    let warnings: [String]
    let nextSteps: [String]
    let timestamp: String
    let model: String?
}

// MARK: - AI History Models

struct AIHistoryResponse: Codable, Sendable {
    let success: Bool
    let data: AIHistoryData
}

struct AIHistoryData: Codable, Sendable {
    let history: [AIChatHistoryItem]
    let pagination: Pagination
}

struct AIChatHistoryItem: Codable, Sendable, Identifiable {
    let id: String
    let type: String
    let prompt: String
    let response: String
    let model: String?
    let tokensUsed: Int?
    let metadata: [String: String]?
    let createdAt: String
}

struct Pagination: Codable, Sendable {
    let total: Int
    let limit: Int
    let offset: Int
    let hasMore: Bool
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
