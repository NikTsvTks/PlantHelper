//
//  APIService.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation
import Combine

class APIService: ObservableObject, APIServiceProtocol {
    static let shared = APIService()
    
    private let session = URLSession.shared
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()
    
    @Published var isAuthenticated = false
    @Published var currentUser: APIUser?
    
    private init() {
        decoder.dateDecodingStrategy = .iso8601
        encoder.dateEncodingStrategy = .iso8601
        loadAuthState()
    }
    
    // MARK: - Authentication
    
    func register(email: String, password: String) async throws -> AuthResponse {
        print("🔐 [API] Starting registration for email: \(email)")
        let request = RegisterRequest(email: email, password: password)
        print("📤 [API] Register request: \(request)")
        let response = try await performAuthRequest(endpoint: "/auth/register", body: request)
        print("📥 [API] Register response: \(response)")
        return response
    }
    
    func login(email: String, password: String) async throws -> AuthResponse {
        print("🔐 [API] Starting login for email: \(email)")
        let request = LoginRequest(email: email, password: password)
        print("📤 [API] Login request: \(request)")
        let response = try await performAuthRequest(endpoint: "/auth/login", body: request)
        print("📥 [API] Login response: \(response)")
        
        await MainActor.run {
            self.isAuthenticated = true
            self.currentUser = response.data.user
            self.saveAuthToken(response.data.token)
            print("✅ [API] Authentication state updated: isAuthenticated = \(self.isAuthenticated)")
        }
        
        return response
    }
    
    func logout() {
        isAuthenticated = false
        currentUser = nil
        UserDefaults.standard.removeObject(forKey: APIConfig.authTokenKey)
        UserDefaults.standard.removeObject(forKey: APIConfig.userKey)
    }
    
    // MARK: - Plants
    
    func getPlants() async throws -> [APIPlant] {
        print("🌱 [API] Getting all plants...")
        let response: PlantsResponse = try await performGetRequest(endpoint: "/plants")
        print("✅ [API] Retrieved \(response.data.count) plants")
        return response.data
    }
    
    func getPlant(id: String) async throws -> APIPlant {
        print("🌱 [API] Getting plant with ID: \(id)")
        let plant: APIPlant = try await performGetRequest(endpoint: "/plants/\(id)")
        print("✅ [API] Retrieved plant: \(plant.name)")
        return plant
    }
    
    func createPlant(_ plant: CreatePlantRequest) async throws -> APIPlant {
        print("🌱 [API] Creating new plant: \(plant.name)")
        let response: CreatePlantResponse = try await performPostRequest(endpoint: "/plants", body: plant)
        print("✅ [API] Plant created successfully: \(response.data.name)")
        return response.data
    }
    
    func updatePlant(id: String, _ plant: UpdatePlantRequest) async throws -> APIPlant {
        return try await performPutRequest(endpoint: "/plants/\(id)", body: plant)
    }
    
    func deletePlant(id: String) async throws {
        try await performDeleteRequest(endpoint: "/plants/\(id)")
    }
    
    func waterPlant(id: String) async throws -> APIPlant {
        print("💧 [API] Watering plant with ID: \(id)")
        let response: WaterPlantResponse = try await performPostRequest(endpoint: "/plants/\(id)/water", body: EmptyRequest())
        print("✅ [API] Plant watered successfully: \(response.data.name)")
        return response.data
    }
    
    func getPlantsNeedingWater() async throws -> [APIPlant] {
        return try await performGetRequest(endpoint: "/plants/needing-water")
    }
    
    // MARK: - Health Check
    
    func healthCheck() async throws -> Bool {
        do {
            let _: EmptyResponse = try await performGetRequest(endpoint: "/health", requiresAuth: false)
            return true
        } catch {
            return false
        }
    }
    
    // MARK: - Private Methods
    
    private func performAuthRequest<T: Codable>(endpoint: String, body: T) async throws -> AuthResponse {
        let fullURL = APIConfig.baseURL + endpoint
        print("🌐 [API] Making request to: \(fullURL)")
        print("📤 [API] Request body: \(body)")
        
        guard let url = URL(string: fullURL) else {
            print("❌ [API] Invalid URL: \(fullURL)")
            throw APIError(message: "Invalid URL", statusCode: nil)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try encoder.encode(body)
            print("📦 [API] Request body encoded successfully")
        } catch {
            print("❌ [API] Failed to encode request body: \(error)")
            throw APIError(message: "Failed to encode request body", statusCode: nil)
        }
        
        print("🚀 [API] Sending request...")
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [API] Invalid response type")
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        print("📊 [API] Response status: \(httpResponse.statusCode)")
        print("📥 [API] Response data: \(String(data: data, encoding: .utf8) ?? "Unable to decode")")
        
        if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
            do {
                let authResponse = try decoder.decode(AuthResponse.self, from: data)
                print("✅ [API] Successfully decoded AuthResponse")
                return authResponse
            } catch {
                print("❌ [API] Failed to decode AuthResponse: \(error)")
                throw APIError(message: "Failed to decode response", statusCode: httpResponse.statusCode)
            }
        } else {
            do {
                let errorResponse = try decoder.decode(APIError.self, from: data)
                print("❌ [API] API Error: \(errorResponse)")
                throw errorResponse
            } catch {
                print("❌ [API] Request failed with status \(httpResponse.statusCode)")
                throw APIError(message: "Request failed with status \(httpResponse.statusCode)", statusCode: httpResponse.statusCode)
            }
        }
    }
    
    private func performGetRequest<T: Codable>(endpoint: String, requiresAuth: Bool = true) async throws -> T {
        let fullURL = APIConfig.baseURL + endpoint
        print("🌐 [API] Making GET request to: \(fullURL)")
        
        guard let url = URL(string: fullURL) else {
            print("❌ [API] Invalid URL: \(fullURL)")
            throw APIError(message: "Invalid URL", statusCode: nil)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if requiresAuth {
            if let token = getAuthToken() {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                print("🔑 [API] Added authorization header")
            } else {
                print("❌ [API] No authentication token available")
                throw APIError(message: "No authentication token", statusCode: 401)
            }
        }
        
        print("🚀 [API] Sending GET request...")
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [API] Invalid response type")
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        print("📊 [API] Response status: \(httpResponse.statusCode)")
        print("📥 [API] Response data: \(String(data: data, encoding: .utf8) ?? "Unable to decode")")
        
        if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
            do {
                let result = try decoder.decode(T.self, from: data)
                print("✅ [API] Successfully decoded response")
                return result
            } catch {
                print("❌ [API] Failed to decode response: \(error)")
                throw APIError(message: "Failed to decode response", statusCode: httpResponse.statusCode)
            }
        } else {
            do {
                let errorResponse = try decoder.decode(APIError.self, from: data)
                print("❌ [API] API Error: \(errorResponse)")
                throw errorResponse
            } catch {
                print("❌ [API] Request failed with status \(httpResponse.statusCode)")
                throw APIError(message: "Request failed with status \(httpResponse.statusCode)", statusCode: httpResponse.statusCode)
            }
        }
    }
    
    private func performPostRequest<T: Codable, U: Codable>(endpoint: String, body: T) async throws -> U {
        let fullURL = APIConfig.baseURL + endpoint
        print("🌐 [API] Making POST request to: \(fullURL)")
        print("📤 [API] Request body: \(body)")
        
        guard let url = URL(string: fullURL) else {
            print("❌ [API] Invalid URL: \(fullURL)")
            throw APIError(message: "Invalid URL", statusCode: nil)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if let token = getAuthToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            print("🔑 [API] Added authorization header")
        } else {
            print("❌ [API] No authentication token available")
            throw APIError(message: "No authentication token", statusCode: 401)
        }
        
        do {
            request.httpBody = try encoder.encode(body)
            print("📦 [API] Request body encoded successfully")
        } catch {
            print("❌ [API] Failed to encode request body: \(error)")
            throw APIError(message: "Failed to encode request body", statusCode: nil)
        }
        
        print("🚀 [API] Sending POST request...")
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [API] Invalid response type")
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        print("📊 [API] Response status: \(httpResponse.statusCode)")
        print("📥 [API] Response data: \(String(data: data, encoding: .utf8) ?? "Unable to decode")")
        
        if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
            do {
                let result = try decoder.decode(U.self, from: data)
                print("✅ [API] Successfully decoded response")
                return result
            } catch {
                print("❌ [API] Failed to decode response: \(error)")
                throw APIError(message: "Failed to decode response", statusCode: httpResponse.statusCode)
            }
        } else {
            do {
                let errorResponse = try decoder.decode(APIError.self, from: data)
                print("❌ [API] API Error: \(errorResponse)")
                throw errorResponse
            } catch {
                print("❌ [API] Request failed with status \(httpResponse.statusCode)")
                throw APIError(message: "Request failed with status \(httpResponse.statusCode)", statusCode: httpResponse.statusCode)
            }
        }
    }
    
    private func performPutRequest<T: Codable, U: Codable>(endpoint: String, body: T) async throws -> U {
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            throw APIError(message: "Invalid URL", statusCode: nil)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if let token = getAuthToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        } else {
            throw APIError(message: "No authentication token", statusCode: 401)
        }
        
        do {
            request.httpBody = try encoder.encode(body)
        } catch {
            throw APIError(message: "Failed to encode request body", statusCode: nil)
        }
        
        return try await performRequest(request)
    }
    
    private func performDeleteRequest(endpoint: String) async throws {
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            throw APIError(message: "Invalid URL", statusCode: nil)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if let token = getAuthToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        } else {
            throw APIError(message: "No authentication token", statusCode: 401)
        }
        
        let _: EmptyResponse = try await performRequest(request)
    }
    
    private func performRequest<T: Codable>(_ request: URLRequest) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError(message: "Invalid response", statusCode: nil)
            }
            
            if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                if T.self == EmptyResponse.self {
                    return EmptyResponse() as! T
                }
                
                do {
                    return try decoder.decode(T.self, from: data)
                } catch {
                    throw APIError(message: "Failed to decode response", statusCode: httpResponse.statusCode)
                }
            } else {
                do {
                    let errorResponse = try decoder.decode(APIError.self, from: data)
                    throw errorResponse
                } catch {
                    throw APIError(message: "Request failed with status \(httpResponse.statusCode)", statusCode: httpResponse.statusCode)
                }
            }
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError(message: error.localizedDescription, statusCode: nil)
        }
    }
    
    func getAuthToken() -> String? {
        return UserDefaults.standard.string(forKey: APIConfig.authTokenKey)
    }
    
    var authToken: String? {
        return getAuthToken()
    }
    
    func getCurrentUser() async throws -> APIUser {
        guard let user = currentUser else {
            throw APIError(message: "User not found", statusCode: nil)
        }
        return user
    }
    
    private func saveAuthToken(_ token: String) {
        UserDefaults.standard.set(token, forKey: APIConfig.authTokenKey)
    }
    
    private func loadAuthState() {
        if let token = getAuthToken(), !token.isEmpty {
            isAuthenticated = true
            // Можно загрузить информацию о пользователе из UserDefaults
            if let userData = UserDefaults.standard.data(forKey: APIConfig.userKey),
               let user = try? decoder.decode(APIUser.self, from: userData) {
                currentUser = user
            }
        }
    }
}

// MARK: - AI Methods

extension APIService {
    
    // Получить совет по конкретному растению
    func getPlantAdvice(_ request: AIPlantAdviceRequest) async throws -> AIAdviceResponse {
        let url = URL(string: "\(APIConfig.baseURL)/api/ai/plant-advice")!
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(getAuthToken() ?? "")", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let jsonData = try JSONEncoder().encode(request)
        urlRequest.httpBody = jsonData
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        if httpResponse.statusCode == 200 {
            // Отладочная информация
            if let responseString = String(data: data, encoding: .utf8) {
                print("🤖 [AI] Plant advice response: \(responseString)")
            }
            
            do {
                let adviceResponse = try JSONDecoder().decode(AIAdviceResponse.self, from: data)
                return adviceResponse
            } catch {
                print("🤖 [AI] Decoding error: \(error)")
                print("🤖 [AI] Raw data: \(String(data: data, encoding: .utf8) ?? "nil")")
                throw error
            }
        } else {
            let error = try JSONDecoder().decode(APIError.self, from: data)
            throw error
        }
    }
    
    // Получить общие советы по уходу за растениями
    func getGeneralAdvice(_ request: AIGeneralAdviceRequest) async throws -> AIAdviceResponse {
        let url = URL(string: "\(APIConfig.baseURL)/api/ai/general-advice")!
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(getAuthToken() ?? "")", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let jsonData = try JSONEncoder().encode(request)
        urlRequest.httpBody = jsonData
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        if httpResponse.statusCode == 200 {
            // Отладочная информация
            if let responseString = String(data: data, encoding: .utf8) {
                print("🤖 [AI] General advice response: \(responseString)")
            }
            
            do {
                let adviceResponse = try JSONDecoder().decode(AIAdviceResponse.self, from: data)
                return adviceResponse
            } catch {
                print("🤖 [AI] Decoding error: \(error)")
                print("🤖 [AI] Raw data: \(String(data: data, encoding: .utf8) ?? "nil")")
                throw error
            }
        } else {
            let error = try JSONDecoder().decode(APIError.self, from: data)
            throw error
        }
    }
    
    // Проверка доступности AI сервиса
    func checkAIHealth() async throws -> Bool {
        let url = URL(string: "\(APIConfig.baseURL)/api/ai/health")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(getAuthToken() ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        return httpResponse.statusCode == 200
    }
}

// MARK: - Empty Request/Response

struct EmptyRequest: Codable {
    init() {}
}

struct EmptyResponse: Codable {
    init() {}
}