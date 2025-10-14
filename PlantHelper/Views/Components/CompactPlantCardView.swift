//
//  CompactPlantCardView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct CompactPlantCardView: View {
    let plant: Plant
    @EnvironmentObject var plantStore: PlantStore
    @State private var showAdviceModal = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Заголовок с иконкой и статусом
            HStack(spacing: 4) {
                PlantImageView(plant: plant)
                    .frame(width: 16, height: 16)
                    .cornerRadius(3)
                
                VStack(alignment: .leading, spacing: 1) {
                    Text(plant.name)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(0.8)
                    
                    Text(plant.species)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(0.8)
                }
                
                Spacer()
                
                // Компактный статус
                CompactStatusView(plant: plant)
            }
            
            // Компактная информация о поливе
            HStack {
                Text(plant.wateringFrequency.rawValue)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                
                Spacer()
                
                if plant.needsWatering {
                    Text("Сейчас")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                } else {
                    Text("\(plant.daysUntilNextWatering)д")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(Color(.systemGray6))
            .cornerRadius(4)
            
            // Кнопки действий
            VStack(spacing: 4) {
                // Кнопка полива (если нужна)
                if plant.needsWatering {
                    Button(action: {
                        Task {
                            do {
                                try await plantStore.waterPlant(plant)
                            } catch {
                                print("Failed to water plant: \(error)")
                            }
                        }
                    }) {
                        HStack {
                            Image(systemName: "drop.fill")
                                .font(.caption2)
                            Text("Полить")
                                .font(.caption2)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                        .background(Color.blue)
                        .cornerRadius(4)
                    }
                }
                
                // Кнопка получения совета
                Button(action: {
                    showAdviceModal = true
                }) {
                    HStack {
                        Image(systemName: "brain.head.profile")
                            .font(.caption2)
                        Text("Совет")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 3)
                    .background(AppColors.primary)
                    .cornerRadius(4)
                }
            }
        }
        .padding(4)
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
        .sheet(isPresented: $showAdviceModal) {
            PlantAdviceModal(plant: plant)
        }
    }
}

struct CompactStatusView: View {
    let plant: Plant
    
    var body: some View {
        if plant.needsWatering {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.caption2)
        } else {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.caption2)
        }
    }
}


#Preview {
    LazyVGrid(columns: [
        GridItem(.flexible()),
        GridItem(.flexible())
    ], spacing: 8) {
        CompactPlantCardView(plant: Plant(
            name: "Фикус Бенджамина",
            species: "Ficus benjamina",
            wateringFrequency: .weekly,
            notes: "Любит свет",
            location: "Гостиная"
        ))
        .environmentObject(PlantStore())
        
        CompactPlantCardView(plant: Plant(
            name: "Монстера",
            species: "Monstera deliciosa",
            wateringFrequency: .everyThreeDays,
            notes: "Нужна опора",
            location: "Спальня"
        ))
        .environmentObject(PlantStore())
    }
    .padding()
}
