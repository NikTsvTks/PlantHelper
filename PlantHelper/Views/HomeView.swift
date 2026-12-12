//
//  HomeView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var plantStore: PlantStore

    private var plantsNeedingWater: [Plant] {
        plantStore.plants.filter { $0.needsWatering }
    }

    private var recentPlants: [Plant] {
        Array(plantStore.plants.sorted { $0.dateAdded > $1.dateAdded }.prefix(3))
    }

    private var hasPlants: Bool {
        !plantStore.plants.isEmpty
    }

    var body: some View {
        NavigationStack {
            Group {
                if hasPlants {
                    List {
                        Section {
                            SummaryCardView()
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                        } header: {
                            Text("Обзор")
                        }

                        if !plantsNeedingWater.isEmpty {
                            Section("Требуют полива") {
                                ForEach(plantsNeedingWater) { plant in
                                    PlantRowView(plant: plant)
                                }
                            }
                        }

                        if !recentPlants.isEmpty {
                            Section("Недавно добавленные") {
                                ForEach(recentPlants) { plant in
                                    PlantRowView(plant: plant)
                                }
                            }
                        }

                        Section {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 12) {
                                    ForEach(plantStore.plants) { plant in
                                        NavigationLink(destination: PlantDetailView(plant: plant)) {
                                            CompactPlantCardView(plant: plant)
                                                .frame(width: 170)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16))
                            .listRowSeparator(.hidden)
                        } header: {
                            Text("Все растения")
                        }
                    }
                    .listStyle(.insetGrouped)
                } else {
                    PlantCollectionStatus {
                        AppEmptyStateView(
                            icon: AppImages.leafIcon,
                            title: "Пока нет растений",
                            message: "Добавьте первое растение, чтобы начать вести уход."
                        )
                        .padding()
                    }
                }
            }
            .refreshable { await plantStore.refresh() }
            .navigationTitle("Мои растения")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(destination: PlantEditorView()) {
                        Label("Добавить растение", systemImage: AppImages.plusIcon)
                    }
                }
            }
        }
    }
}

struct SummaryCardView: View {
    @EnvironmentObject private var plantStore: PlantStore

    private var plantsNeedingWater: [Plant] {
        plantStore.plants.filter { $0.needsWatering }
    }

    private var healthyPlants: [Plant] {
        plantStore.plants.filter { $0.isHealthy }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Общая статистика", systemImage: AppImages.leafIcon)
                .font(.headline)
                .foregroundStyle(.primary)

            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    StatItemView(
                        title: "Всего",
                        value: "\(plantStore.plants.count)",
                        icon: AppImages.leafIcon,
                        color: .green
                    )

                    StatItemView(
                        title: "Полив",
                        value: "\(plantsNeedingWater.count)",
                        icon: AppImages.waterIcon,
                        color: plantsNeedingWater.isEmpty ? .green : .orange
                    )

                    StatItemView(
                        title: "Здоровые",
                        value: "\(healthyPlants.count)",
                        icon: AppImages.heartIcon,
                        color: .green
                    )
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct StatItemView: View {
    let title: String
    let value: String
    let icon: String
    var color: Color = .blue

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.title3)

            Text(value)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value)")
    }
}

struct PlantRowView: View {
    @EnvironmentObject private var plantStore: PlantStore
    let plant: Plant

    var body: some View {
        NavigationLink(destination: PlantDetailView(plant: plant)) {
            HStack(spacing: 12) {
                PlantImageView(plant: plant)
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(plant.name)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(plant.species)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if !plant.location.isEmpty {
                        Label(plant.location, systemImage: "location")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if plant.needsWatering {
                    Label("Полив", systemImage: AppImages.waterIcon)
                        .font(.caption)
                        .foregroundStyle(.orange)
                } else {
                    Text("Через \(plant.daysUntilNextWatering) дн.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            if plant.needsWatering {
                Button {
                    waterPlant(plant)
                } label: {
                    Label(AppStrings.waterPlant, systemImage: AppImages.waterIcon)
                }
                .tint(.blue)
            }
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

#if DEBUG
#Preview {
    HomeView()
        .fixturePreview()
}
#endif
