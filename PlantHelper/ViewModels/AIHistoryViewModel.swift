//
//  AIHistoryViewModel.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AIHistoryViewModel: ObservableObject {
    @Published var historyItems: [AIChatHistoryItem] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?
    @Published var hasMore = false
    
    private let apiService: AIServiceProtocol
    private let errorHandler: ErrorHandler
    private let limit = 50
    private var currentOffset = 0
    private var totalItems = 0
    
    init(apiService: AIServiceProtocol = APIService.shared, errorHandler: ErrorHandler? = nil) {
        self.apiService = apiService
        self.errorHandler = errorHandler ?? ErrorHandler()
    }
    
    // MARK: - Public Methods
    
    func loadHistory() async {
        guard !isLoading else { return }
        
        isLoading = true
        errorMessage = nil
        currentOffset = 0
        
        do {
            let response = try await apiService.getAIHistory(limit: limit, offset: currentOffset)
            
            historyItems = response.data.history
            hasMore = response.data.pagination.hasMore
            totalItems = response.data.pagination.total
            currentOffset = response.data.pagination.offset + response.data.history.count
            
            print("📜 [AIHistory] Loaded \(historyItems.count) items, hasMore: \(hasMore)")
        } catch {
            errorMessage = error.localizedDescription
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    func loadMore() async {
        guard !isLoadingMore && hasMore else { return }
        
        isLoadingMore = true
        
        do {
            let response = try await apiService.getAIHistory(limit: limit, offset: currentOffset)
            
            historyItems.append(contentsOf: response.data.history)
            hasMore = response.data.pagination.hasMore
            currentOffset = response.data.pagination.offset + response.data.history.count
            
            print("📜 [AIHistory] Loaded \(response.data.history.count) more items, hasMore: \(hasMore)")
        } catch {
            errorMessage = error.localizedDescription
            errorHandler.handle(error)
        }
        
        isLoadingMore = false
    }
    
    func refresh() async {
        await loadHistory()
    }
    
    // MARK: - Computed Properties
    
    var isEmpty: Bool {
        historyItems.isEmpty && !isLoading
    }
    
    var formattedDate: (String) -> String {
        { dateString in
            let formatterWithFractional = ISO8601DateFormatter()
            formatterWithFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            
            let formatterStandard = ISO8601DateFormatter()
            formatterStandard.formatOptions = [.withInternetDateTime]
            
            if let date = formatterWithFractional.date(from: dateString) ?? formatterStandard.date(from: dateString) {
                let displayFormatter = DateFormatter()
                displayFormatter.dateStyle = .medium
                displayFormatter.timeStyle = .short
                displayFormatter.locale = Locale(identifier: "ru_RU")
                return displayFormatter.string(from: date)
            }
            
            return dateString
        }
    }
}

