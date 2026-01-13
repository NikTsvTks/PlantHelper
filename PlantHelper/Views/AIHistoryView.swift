//
//  AIHistoryView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct AIHistoryView: View {
    @StateObject private var viewModel = AIHistoryViewModel()
    
    var body: some View {
        ZStack {
            if viewModel.isLoading && viewModel.historyItems.isEmpty {
                ProgressView("Загрузка истории...")
            } else if viewModel.isEmpty {
                emptyStateView
            } else {
                historyListView
            }
        }
        .navigationTitle("История запросов")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    Task {
                        await viewModel.refresh()
                    }
                }) {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(viewModel.isLoading)
            }
        }
        .task {
            await viewModel.loadHistory()
        }
        .alert("Ошибка", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            if let error = viewModel.errorMessage {
                Text(error)
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("История пуста")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Здесь будут отображаться ваши запросы к AI помощнику")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
    
    // MARK: - History List
    
    private var historyListView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.historyItems) { item in
                    HistoryItemCard(item: item, formattedDate: viewModel.formattedDate)
                }
                
                // Кнопка загрузки еще
                if viewModel.hasMore {
                    Button(action: {
                        Task {
                            await viewModel.loadMore()
                        }
                    }) {
                        HStack {
                            if viewModel.isLoadingMore {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                            Text(viewModel.isLoadingMore ? "Загрузка..." : "Загрузить еще")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppColors.cardBackground)
                        .cornerRadius(10)
                    }
                    .disabled(viewModel.isLoadingMore)
                    .padding(.horizontal)
                }
            }
            .padding()
        }
        .refreshable {
            await viewModel.refresh()
        }
    }
}

// MARK: - History Item Card

struct HistoryItemCard: View {
    let item: AIChatHistoryItem
    let formattedDate: (String) -> String
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Заголовок с датой
            HStack {
                Image(systemName: "brain.head.profile")
                    .foregroundColor(AppColors.primary)
                    .font(.caption)
                
                Text(formattedDate(item.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // Информация о модели и токенах
                if let model = item.model {
                    Text(model)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppColors.cardBackground)
                        .cornerRadius(4)
                }
                
                if let tokens = item.tokensUsed {
                    Label("\(tokens)", systemImage: "chart.bar.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            // Вопрос
            VStack(alignment: .leading, spacing: 4) {
                Text("❓ Вопрос")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.primary)
                
                Text(item.prompt)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.cardBackground)
            .cornerRadius(8)
            
            // Ответ
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("💡 Ответ")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.accent)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation {
                            isExpanded.toggle()
                        }
                    }) {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if isExpanded {
                    Text(item.response)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                        .transition(.opacity)
                } else {
                    Text(item.response)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                        .lineLimit(3)
                        .truncationMode(.tail)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.accent.opacity(0.1))
            .cornerRadius(8)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    AIHistoryView()
}

