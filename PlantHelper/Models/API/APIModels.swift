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
    let isHealthy: Bool?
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

struct ForgotPasswordRequest: Codable {
    let email: String
}

struct ForgotPasswordResponse: Codable {
    let success: Bool
    let token: String
    let expiresAt: String
}

struct ResetPasswordRequest: Codable {
    let token: String
    let password: String
}

struct SimpleAPIResponse: Codable {
    let success: Bool
    let message: String
}

// MARK: - API Error Models

struct APIError: Codable, Error, LocalizedError {
    let message: String
    let statusCode: Int?
    
    var errorDescription: String? {
        return message
    }
}

// MARK: - AI Models

struct AIPlantAdviceRequest: Codable {
    let plantName: String
    let species: String
    let wateringFrequency: String
    let location: String
    let question: String
}

struct AIGeneralAdviceRequest: Codable {
    let topic: String
    let question: String
}

struct AIAdviceResponse: Codable {
    let success: Bool
    let message: String
    let data: AIAdviceData
}

struct AIAdviceData: Codable {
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

struct AIHistoryResponse: Codable {
    let success: Bool
    let data: AIHistoryData
}

struct AIHistoryData: Codable {
    let history: [AIChatHistoryItem]
    let pagination: Pagination
}

struct AIChatHistoryItem: Codable, Identifiable {
    let id: String
    let type: String
    let prompt: String
    let response: String
    let model: String?
    let tokensUsed: Int?
    let metadata: [String: String]?
    let createdAt: String
}

struct Pagination: Codable {
    let total: Int
    let limit: Int
    let offset: Int
    let hasMore: Bool
}

// MARK: - API Configuration

struct APIConfig {
    #if targetEnvironment(simulator)
    static let baseURL = "http://localhost:3000"
    #else
    static let baseURL = "http://192.168.5.157:3000"
    #endif
    static let authTokenKey = "auth_token"
    static let userKey = "current_user"
    static let timeout: TimeInterval = 30.0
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
