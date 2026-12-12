//
//  CompactPlantCardView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct CompactPlantCardView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @Environment(\.aiService) private var aiService
    let plant: Plant
    @State private var selectedAdvicePlant: Plant?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PlantImageView(plant: plant)
                .frame(height: 110)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    CompactStatusBadgeView(plant: plant)
                }

            VStack(alignment: .leading, spacing: 6) {
                Text(plant.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(plant.species)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Label(plant.wateringFrequency.rawValue, systemImage: AppImages.waterIcon)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    if plant.needsWatering {
                        Text("Сейчас")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)
                    } else {
                        Text("Через \(plant.daysUntilNextWatering) дн.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            HStack(spacing: 8) {
                if plant.needsWatering {
                    Button {
                        waterPlant(plant)
                    } label: {
                        Label("Полить", systemImage: AppImages.waterIcon)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }

                Button {
                    selectedAdvicePlant = plant
                } label: {
                    Label("Совет", systemImage: AppImages.brainIcon)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(.separator).opacity(0.2), lineWidth: 1)
        )
        .sheet(item: $selectedAdvicePlant) { plant in
            if let aiService { PlantAdviceModal(plant: plant, apiService: aiService) }
        }
    }

    private func waterPlant(_ plant: Plant) {
        Task {
            do {
                try await plantStore.waterPlant(plant)
            } catch {
                plantStore.report(error)
            }
        }
    }
}

struct CompactStatusBadgeView: View {
    let plant: Plant
    
    var body: some View {
        Image(systemName: plant.needsWatering ? "drop.fill" : "checkmark.circle.fill")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(plant.needsWatering ? .orange : .green)
            .padding(6)
            .background(.ultraThinMaterial, in: Circle())
            .padding(6)
    }
}


#if DEBUG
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
        .fixturePreview()
        
        CompactPlantCardView(plant: Plant(
            name: "Монстера",
            species: "Monstera deliciosa",
            wateringFrequency: .everyThreeDays,
            notes: "Нужна опора",
            location: "Спальня"
        ))
        .fixturePreview()
    }
    .padding()
}
#endif
