//
//  AIChatViewModel.swift
//  PlantHelper
//
//  Created by Никита Цветков on 13/10/2025.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AIChatViewModel: ObservableObject {
    @Published var question = ""
    @Published var advice = ""
    @Published var adviceData: AIAdviceData?
    @Published var isLoading = false
    
    private let apiService: AIServiceProtocol
    private let errorHandler: ErrorHandler
    
    init(apiService: AIServiceProtocol = APIService.shared, errorHandler: ErrorHandler? = nil) {
        self.apiService = apiService
        self.errorHandler = errorHandler ?? ErrorHandler()
    }
    
    // MARK: - Public Methods
    
    func getAdvice() async {
        guard !question.isEmpty else { return }
        
        isLoading = true
        advice = ""
        adviceData = nil
        
        do {
            let request = AIGeneralAdviceRequest(
                topic: "Уход за растениями",
                question: question
            )
            let response = try await apiService.getGeneralAdvice(request)
            
            advice = response.data.advice
            adviceData = response.data
        } catch {
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    func clearAdvice() {
        advice = ""
        adviceData = nil
        question = ""
    }
    
    // MARK: - Computed Properties
    
    var canGetAdvice: Bool {
        !question.isEmpty
    }
    
    var hasAdvice: Bool {
        !advice.isEmpty
    }
    
    var model: String? {
        adviceData?.model
    }
    
}
