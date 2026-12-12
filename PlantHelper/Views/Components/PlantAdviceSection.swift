import SwiftUI

struct PlantAdviceSection: View {
    let plant: Plant
    @StateObject private var viewModel: AdviceViewModel
    @State private var request: UUID?
    @State private var isExpanded = false
    
    init(plant: Plant, apiService: any AIServiceProtocol) {
        self.plant = plant
        _viewModel = StateObject(wrappedValue: AdviceViewModel(service: apiService))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Заголовок секции (вся область кликабельна)
            Button(action: {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isExpanded.toggle()
                }
            }) {
                HStack {
                    Image(systemName: AppImages.brainIcon)
                        .foregroundColor(AppColors.primary)
                        .font(.title2)
                    
                    Text("AI Совет")
                        .font(AppFonts.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(AppColors.primary)
                        .font(.subheadline)
                }
                .contentShape(Rectangle()) // Делаем всю область кликабельной
            }
            .buttonStyle(PlainButtonStyle()) // Убираем стандартный стиль кнопки
            
            if isExpanded {
                VStack(spacing: 16) {
                    // Поле для вопроса
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Задайте вопрос о \(plant.name)")
                            .font(AppFonts.subheadline)
                            .foregroundColor(AppColors.textSecondary)
                        
                        TextField("Например: Почему желтеют листья?", text: $viewModel.question, axis: .vertical)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .lineLimit(2...4)
                    }
                    
                    // Кнопка получения совета
                    Button(action: {
                        request = UUID()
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
                        .padding(.vertical, 16) // Увеличиваем вертикальные отступы
                        .padding(.horizontal, 20) // Добавляем горизонтальные отступы
                        .background(viewModel.canGetAdvice ? AppColors.primary : AppColors.textSecondary)
                        .foregroundColor(.white)
                        .cornerRadius(UIConstants.cornerRadius)
                    }
                    .disabled(!viewModel.canGetAdvice || viewModel.isLoading)
                    
                    // Отображение совета
                    if viewModel.hasAdvice {
                        adviceContent
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .padding()
        .background(AppColors.cardBackground)
        .cornerRadius(UIConstants.cornerRadius)

        .appErrorAlert($viewModel.issue)
        .task(id: request) {
            guard request != nil else { return }
            await viewModel.getAdvice(for: plant)
        }
    }
    
    private var adviceContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Основной совет
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("💡 Совет")
                        .font(AppFonts.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.primary)
                    
                    Text("для \(plant.name)")
                        .font(AppFonts.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Text(viewModel.advice)
                    .font(AppFonts.body)
                    .padding()
                    .background(AppColors.background)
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
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
    }
}
