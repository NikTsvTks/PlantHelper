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
    
    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()
    
    @Published var isAuthenticated = false
    @Published var currentUser: APIUser?
    
    private init() {
        // Настройка URLSession с таймаутом
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = APIConfig.timeout
        configuration.timeoutIntervalForResource = APIConfig.timeout
        configuration.waitsForConnectivity = false
        self.session = URLSession(configuration: configuration)
        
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
        
        await MainActor.run {
            self.isAuthenticated = true
            self.currentUser = response.data.user
            self.saveAuthToken(response.data.token)
            self.saveCurrentUser(response.data.user)
            print("✅ [API] Authentication state updated after registration: isAuthenticated = \(self.isAuthenticated)")
        }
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
            self.saveCurrentUser(response.data.user)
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
    
    func forgotPassword(email: String) async throws -> ForgotPasswordResponse {
        print("🔐 [API] Starting forgot password for email: \(email)")
        let request = ForgotPasswordRequest(email: email)
        print("📤 [API] Forgot password request: \(request)")
        let response = try await performForgotPasswordRequest(endpoint: "/auth/forgot", body: request)
        print("📥 [API] Forgot password response: \(response)")
        return response
    }
    
    func resetPassword(token: String, password: String) async throws -> SimpleAPIResponse {
        print("🔐 [API] Starting reset password")
        let request = ResetPasswordRequest(token: token, password: password)
        print("📤 [API] Reset password request")
        let response = try await performSimpleRequest(endpoint: "/auth/reset", body: request)
        print("📥 [API] Reset password response: \(response)")
        return response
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
        request.timeoutInterval = APIConfig.timeout
        
        do {
            request.httpBody = try encoder.encode(body)
            print("📦 [API] Request body encoded successfully")
        } catch {
            print("❌ [API] Failed to encode request body: \(error)")
            throw APIError(message: "Failed to encode request body", statusCode: nil)
        }
        
        print("🚀 [API] Sending request...")
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            print("❌ [API] Request failed: \(error)")
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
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
    
    private func performSimpleRequest<T: Codable>(endpoint: String, body: T) async throws -> SimpleAPIResponse {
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
        request.timeoutInterval = APIConfig.timeout
        
        do {
            request.httpBody = try encoder.encode(body)
            print("📦 [API] Request body encoded successfully")
        } catch {
            print("❌ [API] Failed to encode request body: \(error)")
            throw APIError(message: "Failed to encode request body", statusCode: nil)
        }
        
        print("🚀 [API] Sending request...")
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            print("❌ [API] Request failed: \(error)")
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [API] Invalid response type")
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        print("📊 [API] Response status: \(httpResponse.statusCode)")
        print("📥 [API] Response data: \(String(data: data, encoding: .utf8) ?? "Unable to decode")")
        
        if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
            do {
                let simpleResponse = try decoder.decode(SimpleAPIResponse.self, from: data)
                print("✅ [API] Successfully decoded SimpleAPIResponse")
                return simpleResponse
            } catch {
                print("❌ [API] Failed to decode SimpleAPIResponse: \(error)")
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
    
    private func performForgotPasswordRequest<T: Codable>(endpoint: String, body: T) async throws -> ForgotPasswordResponse {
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
        request.timeoutInterval = APIConfig.timeout
        
        do {
            request.httpBody = try encoder.encode(body)
            print("📦 [API] Request body encoded successfully")
        } catch {
            print("❌ [API] Failed to encode request body: \(error)")
            throw APIError(message: "Failed to encode request body", statusCode: nil)
        }
        
        print("🚀 [API] Sending request...")
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            print("❌ [API] Request failed: \(error)")
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [API] Invalid response type")
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        print("📊 [API] Response status: \(httpResponse.statusCode)")
        print("📥 [API] Response data: \(String(data: data, encoding: .utf8) ?? "Unable to decode")")
        
        if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
            do {
                let forgotPasswordResponse = try decoder.decode(ForgotPasswordResponse.self, from: data)
                print("✅ [API] Successfully decoded ForgotPasswordResponse")
                return forgotPasswordResponse
            } catch {
                print("❌ [API] Failed to decode ForgotPasswordResponse: \(error)")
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
        request.timeoutInterval = APIConfig.timeout
        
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
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            print("❌ [API] Request failed: \(error)")
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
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
        request.timeoutInterval = APIConfig.timeout
        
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
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            print("❌ [API] Request failed: \(error)")
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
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
        request.timeoutInterval = APIConfig.timeout
        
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
        request.timeoutInterval = APIConfig.timeout
        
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
            // Обработка ошибок сети
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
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
    
    private func saveCurrentUser(_ user: APIUser) {
        if let encoded = try? encoder.encode(user) {
            UserDefaults.standard.set(encoded, forKey: APIConfig.userKey)
        }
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
        urlRequest.timeoutInterval = APIConfig.timeout
        
        let jsonData = try JSONEncoder().encode(request)
        urlRequest.httpBody = jsonData
        
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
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
        urlRequest.timeoutInterval = APIConfig.timeout
        
        let jsonData = try JSONEncoder().encode(request)
        urlRequest.httpBody = jsonData
        
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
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
    
    // Получить историю запросов к AI
    func getAIHistory(limit: Int = 50, offset: Int = 0) async throws -> AIHistoryResponse {
        let limitClamped = min(max(limit, 1), 100) // Ограничиваем от 1 до 100
        let urlString = "\(APIConfig.baseURL)/api/ai/history?limit=\(limitClamped)&offset=\(offset)"
        let url = URL(string: urlString)!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(getAuthToken() ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = APIConfig.timeout
        
        print("🤖 [AI] Fetching history with limit=\(limitClamped), offset=\(offset)")
        
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError(message: "Invalid response", statusCode: nil)
        }
        
        if httpResponse.statusCode == 200 {
            do {
                let historyResponse = try JSONDecoder().decode(AIHistoryResponse.self, from: data)
                print("🤖 [AI] Successfully loaded \(historyResponse.data.history.count) history items")
                return historyResponse
            } catch {
                print("🤖 [AI] History decoding error: \(error)")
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
        request.timeoutInterval = APIConfig.timeout
        
        let (_, response): (Data, URLResponse)
        do {
            (_, response) = try await session.data(for: request)
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw APIError(message: "Превышено время ожидания ответа от сервера. Проверьте подключение к интернету.", statusCode: nil)
                case .notConnectedToInternet:
                    throw APIError(message: "Нет подключения к интернету", statusCode: nil)
                case .cannotFindHost, .cannotConnectToHost:
                    throw APIError(message: "Не удалось подключиться к серверу. Проверьте адрес сервера.", statusCode: nil)
                default:
                    throw APIError(message: "Ошибка сети: \(urlError.localizedDescription)", statusCode: nil)
                }
            }
            throw APIError(message: "Ошибка запроса: \(error.localizedDescription)", statusCode: nil)
        }
        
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
