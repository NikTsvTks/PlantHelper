//
//  PlantCardView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct PlantCardView: View {
    @EnvironmentObject private var plantStore: PlantStore
    let plant: Plant
    @State private var selectedAdvicePlant: Plant?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PlantImageView(plant: plant)
                .frame(height: 160)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    WateringStatusBadgeView(plant: plant)
                }

            VStack(alignment: .leading, spacing: 6) {
                Text(plant.name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(plant.species)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            WateringInfoCard(plant: plant)

            if !plant.location.isEmpty {
                Label(plant.location, systemImage: "location")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                if plant.needsWatering {
                    Button {
                        waterPlant(plant)
                    } label: {
                        Label("Полить сейчас", systemImage: AppImages.waterIcon)
                    }
                    .buttonStyle(.borderedProminent)
                }

                Button {
                    selectedAdvicePlant = plant
                } label: {
                    Label("Получить совет", systemImage: AppImages.brainIcon)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color(.separator).opacity(0.2), lineWidth: 1)
        )
        .sheet(item: $selectedAdvicePlant) { plant in
            PlantAdviceModal(plant: plant)
        }
    }

    private func waterPlant(_ plant: Plant) {
        Task {
            do {
                try await plantStore.waterPlant(plant)
            } catch {
                print("Failed to water plant: \(error)")
            }
        }
    }
}

struct WateringStatusBadgeView: View {
    let plant: Plant
    
    var body: some View {
        Image(systemName: plant.needsWatering ? "drop.fill" : "checkmark.circle.fill")
            .font(.caption.weight(.semibold))
            .foregroundStyle(plant.needsWatering ? .orange : .green)
            .padding(8)
            .background(.ultraThinMaterial, in: Circle())
            .padding(8)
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
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
