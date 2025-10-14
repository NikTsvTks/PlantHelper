//
//  PlantCardView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct PlantCardView: View {
    let plant: Plant
    @EnvironmentObject var plantStore: PlantStore
    @State private var showAdviceModal = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Заголовок карточки
            HStack {
                PlantImageView(plant: plant)
                    .frame(width: 40, height: 40)
                    .cornerRadius(8)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(plant.name)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                    
                    Text(plant.species)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                // Статус полива
                WateringStatusView(plant: plant)
            }
            
            // Информация о поливе
            WateringInfoCard(plant: plant)
            
            // Местоположение
            if !plant.location.isEmpty {
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.blue)
                        .font(.caption)
                    
                    Text(plant.location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
            }
            
            // Кнопки действий
            VStack(spacing: 8) {
                // Кнопка полива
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
                            Text("Полить сейчас")
                        }
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .cornerRadius(8)
                    }
                }
                
                // Кнопка получения совета
                Button(action: {
                    showAdviceModal = true
                }) {
                    HStack {
                        Image(systemName: "brain.head.profile")
                        Text("Получить совет")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(AppColors.primary)
                    .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        .sheet(isPresented: $showAdviceModal) {
            PlantAdviceModal(plant: plant)
        }
    }
}

struct WateringStatusView: View {
    let plant: Plant
    
    var body: some View {
        if plant.needsWatering {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
                
                Text("Полив")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.orange)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(6)
        } else {
            HStack(spacing: 4) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.caption)
                
                Text("ОК")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.green)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.green.opacity(0.1))
            .cornerRadius(6)
        }
    }
}

struct WateringInfoCard: View {
    let plant: Plant
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Частота полива")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(plant.wateringFrequency.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("Следующий полив")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if plant.needsWatering {
                    Text("Сейчас")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                } else {
                    Text("Через \(plant.daysUntilNextWatering) дн.")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

#Preview {
    PlantCardView(plant: Plant(
        name: "Фикус Бенджамина",
        species: "Ficus benjamina",
        wateringFrequency: .weekly,
        notes: "Любит свет и регулярный полив",
        location: "Гостиная"
    ))
    .environmentObject(PlantStore())
    .padding()
}
