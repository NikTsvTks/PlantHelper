//
//  APIServiceProtocol.swift
//  PlantHelper
//
//  Created by Никита Цветков on 13/10/2025.
//

import Foundation

// MARK: - Authentication Protocol

protocol AuthenticationServiceProtocol {
    func login(email: String, password: String) async throws -> AuthResponse
    func register(email: String, password: String) async throws -> AuthResponse
    func getCurrentUser() async throws -> APIUser
    func logout()
    var isAuthenticated: Bool { get }
}

// MARK: - Plant Service Protocol

protocol PlantServiceProtocol {
    func getPlants() async throws -> [APIPlant]
    func getPlant(id: String) async throws -> APIPlant
    func createPlant(_ plant: CreatePlantRequest) async throws -> APIPlant
    func updatePlant(id: String, _ plant: UpdatePlantRequest) async throws -> APIPlant
    func deletePlant(id: String) async throws
    func waterPlant(id: String) async throws -> APIPlant
    func getPlantsNeedingWater() async throws -> [APIPlant]
}

// MARK: - AI Service Protocol

protocol AIServiceProtocol {
    func getPlantAdvice(_ request: AIPlantAdviceRequest) async throws -> AIAdviceResponse
    func getGeneralAdvice(_ request: AIGeneralAdviceRequest) async throws -> AIAdviceResponse
    func getAIHistory(limit: Int, offset: Int) async throws -> AIHistoryResponse
    func checkAIHealth() async throws -> Bool
}

// MARK: - Main API Service Protocol

protocol APIServiceProtocol: AuthenticationServiceProtocol, PlantServiceProtocol, AIServiceProtocol {
    var authToken: String? { get }
    func getAuthToken() -> String?
}
