//
//  PlantAdviceModal.swift
//  PlantHelper
//
//  Created by Никита Цветков on 13/10/2025.
//

import SwiftUI

struct PlantAdviceModal: View {
    let plant: Plant
    @StateObject private var viewModel: PlantAdviceViewModel
    @Environment(\.dismiss) private var dismiss
    
    init(plant: Plant) {
        self.plant = plant
        _viewModel = StateObject(wrappedValue: PlantAdviceViewModel(plant: plant))
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Заголовок с информацией о растении
                    plantHeaderSection
                    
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
            .navigationTitle("Совет для \(plant.name)")
            .navigationBarTitleDisplayMode(.large)
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Закрыть") {
                        dismiss()
                    }
                }
            }
        }
        .withErrorHandling()
        .onAppear {
            // Растение уже установлено в init
        }
    }
    
    // MARK: - Plant Header Section
    
    private var plantHeaderSection: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 24))
                    .foregroundColor(AppColors.primary)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(plant.name)
                        .font(AppFonts.headline)
                        .fontWeight(.semibold)
                    
                    Text(plant.species)
                        .font(AppFonts.body)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
            }
            
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Частота полива")
                        .font(AppFonts.caption)
                        .foregroundColor(AppColors.textSecondary)
                    
                    Text(plant.wateringFrequency.rawValue)
                        .font(AppFonts.subheadline)
                        .fontWeight(.medium)
                }
                
                if !plant.location.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Местоположение")
                            .font(AppFonts.caption)
                            .foregroundColor(AppColors.textSecondary)
                        
                        Text(plant.location)
                            .font(AppFonts.subheadline)
                            .fontWeight(.medium)
                    }
                }
                
                Spacer()
            }
        }
        .padding()
        .background(AppColors.cardBackground)
        .cornerRadius(UIConstants.cornerRadius)
    }
    
    // MARK: - Question Section
    
    private var questionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ваш вопрос")
                .font(AppFonts.headline)
            
            TextField("Например: Как часто поливать \(plant.name)?", text: $viewModel.question, axis: .vertical)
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
                Text(viewModel.isLoading ? AppStrings.aiThinking : "Получить совет")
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
                Text("💡 Совет для \(plant.name)")
                    .font(AppFonts.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.primary)
                
                Text(viewModel.advice)
                    .padding()
                    .background(AppColors.cardBackground)
                    .cornerRadius(UIConstants.cornerRadius)
            }
            
            // Дополнительная информация, если доступна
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
    PlantAdviceModal(plant: Plant(
        name: "Фикус Бенджамина",
        species: "Ficus benjamina",
        wateringFrequency: .weekly,
        notes: "Любит свет и регулярный полив",
        location: "Гостиная"
    ))
}
