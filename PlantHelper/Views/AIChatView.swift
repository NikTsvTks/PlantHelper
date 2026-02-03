//
//  AIChatView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 13/10/2025.
//

import SwiftUI

struct AIChatView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @StateObject private var viewModel = AIChatViewModel()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Заголовок
                    headerSection
                    
                    // Поле для вопроса
                    questionSection
                    
                    // Кнопка получения совета
                    getAdviceButton
                    
                    // Результат
                    if viewModel.hasAdvice {
                        adviceSection
                    }
                }
                .padding()
            }
            .navigationTitle(AppStrings.aiAssistant)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: AIHistoryView()) {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
            }
        }
        .withErrorHandling()
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            Image(systemName: AppImages.brainIcon)
                .font(.system(size: 60))
                .foregroundColor(AppColors.primary)
            
            Text("Общие советы по растениям")
                .font(AppFonts.title2)
                .fontWeight(.semibold)
            
            Text("Получите общие советы по уходу за растениями от искусственного интеллекта")
                .font(AppFonts.body)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }
    
    
    // MARK: - Question Section
    
    private var questionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ваш вопрос")
                .font(AppFonts.headline)
            
            TextField("Например: Как правильно ухаживать за комнатными растениями?", text: $viewModel.question, axis: .vertical)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .lineLimit(3...6)
        }
    }
    
    // MARK: - Get Advice Button
    
    private var getAdviceButton: some View {
        Button(action: {
            Task {
                await viewModel.getAdvice()
            }
        }) {
            HStack {
                if viewModel.isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                        .foregroundColor(.white)
                } else {
                    Image(systemName: AppImages.brainIcon)
                }
                Text(viewModel.isLoading ? AppStrings.aiThinking : AppStrings.getAdvice)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(viewModel.canGetAdvice ? AppColors.primary : AppColors.textSecondary)
            .foregroundColor(.white)
            .cornerRadius(UIConstants.cornerRadius)
        }
        .disabled(!viewModel.canGetAdvice || viewModel.isLoading)
    }
    
    // MARK: - Advice Section
    
    private var adviceSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: AppImages.brainIcon)
                    .foregroundColor(AppColors.primary)
                Text("Совет от AI")
                    .font(AppFonts.headline)
                Spacer()
            }
            
            // Основной совет
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("💡 Совет")
                        .font(AppFonts.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.primary)
                }
                
                Text(viewModel.advice)
                    .padding()
                    .background(AppColors.cardBackground)
                    .cornerRadius(UIConstants.cornerRadius)
            }
            
            // Дополнительная информация
            if let data = viewModel.adviceData {
                VStack(alignment: .leading, spacing: 12) {
                    // Советы
                    if !data.tips.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("✅ Полезные советы")
                                .font(AppFonts.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(AppColors.info)
                            
                            ForEach(data.tips, id: \.self) { tip in
                                HStack(alignment: .top) {
                                    Text("•")
                                        .foregroundColor(AppColors.info)
                                    Text(tip)
                                        .font(AppFonts.caption)
                                }
                            }
                        }
                        .padding()
                        .background(AppColors.info.opacity(0.1))
                        .cornerRadius(UIConstants.cornerRadius)
                    }
                    
                    // Предупреждения
                    if !data.warnings.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("⚠️ Важно помнить")
                                .font(AppFonts.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(AppColors.warning)
                            
                            ForEach(data.warnings, id: \.self) { warning in
                                HStack(alignment: .top) {
                                    Text("•")
                                        .foregroundColor(AppColors.warning)
                                    Text(warning)
                                        .font(AppFonts.caption)
                                }
                            }
                        }
                        .padding()
                        .background(AppColors.warning.opacity(0.1))
                        .cornerRadius(UIConstants.cornerRadius)
                    }
                    
                    // Следующие шаги
                    if !data.nextSteps.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("🎯 Следующие шаги")
                                .font(AppFonts.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(AppColors.accent)
                            
                            ForEach(data.nextSteps, id: \.self) { step in
                                HStack(alignment: .top) {
                                    Text("•")
                                        .foregroundColor(AppColors.accent)
                                    Text(step)
                                        .font(AppFonts.caption)
                                }
                            }
                        }
                        .padding()
                        .background(AppColors.accent.opacity(0.1))
                        .cornerRadius(UIConstants.cornerRadius)
                    }
                }
            }
        }
    }
    
}

#Preview {
    AIChatView()
        .environmentObject(PlantStore())
}
