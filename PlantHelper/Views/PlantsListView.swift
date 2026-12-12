//
//  PlantsListView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct PlantsListView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var searchText = ""
    @State private var selectedFilter: PlantFilter = .all

    private var filteredPlants: [Plant] {
        var plants = plantStore.plants

        switch selectedFilter {
        case .all:
            break
        case .needsWatering:
            plants = plants.filter { $0.needsWatering }
        case .healthy:
            plants = plants.filter { $0.isHealthy }
        case .recent:
            plants = plants.sorted { $0.dateAdded > $1.dateAdded }
        }

        if !searchText.isEmpty {
            plants = plants.filter { plant in
                plant.name.localizedCaseInsensitiveContains(searchText) ||
                plant.species.localizedCaseInsensitiveContains(searchText) ||
                plant.location.localizedCaseInsensitiveContains(searchText)
            }
        }

        return plants
    }

    var body: some View {
        NavigationStack {
            Group {
                if plantStore.plants.isEmpty {
                    PlantCollectionStatus { emptyStateView }
                } else {
                    plantsListView.overlay {
                        if filteredPlants.isEmpty { emptyStateView }
                    }
                }
            }
            .refreshable { await plantStore.refresh() }
            .navigationTitle("Все растения")
            .searchable(text: $searchText, prompt: "Поиск растений")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(destination: PlantEditorView()) {
                        Label("Добавить растение", systemImage: AppImages.plusIcon)
                    }
                }
            }
        }
    }

    private var plantsListView: some View {
        List {
            Section {
                if dynamicTypeSize.isAccessibilitySize {
                    filterPicker.pickerStyle(.menu)
                } else {
                    filterPicker.pickerStyle(.segmented)
                }
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            .listRowBackground(Color.clear)

            ForEach(filteredPlants) { plant in
                NavigationLink(destination: PlantDetailView(plant: plant)) {
                    PlantListRowView(plant: plant)
                }
            }
            .onDelete(perform: deletePlants)
        }
        .listStyle(.insetGrouped)
    }

    private var filterPicker: some View {
        Picker("Фильтр", selection: $selectedFilter) {
            ForEach(PlantFilter.allCases, id: \.self) { filter in
                Text(filter.rawValue).tag(filter)
            }
        }
    }

    private var emptyStateView: some View {
        Group {
            if plantStore.plants.isEmpty {
                EmptyStateView()
            } else {
                AppEmptyStateView(
                    icon: AppImages.leafIcon,
                    title: "Ничего не найдено",
                    message: "Попробуйте изменить фильтр или запрос поиска.",
                    actionTitle: "Сбросить фильтры",
                    action: resetFilters
                )
            }
        }
        .padding()
    }

    private func deletePlants(offsets: IndexSet) {
        let visible = filteredPlants
        let plants = offsets.compactMap { visible.indices.contains($0) ? visible[$0] : nil }
        Task {
            do {
                try await plantStore.deletePlants(plants)
            } catch {
                plantStore.report(error)
            }
        }
    }

    private func resetFilters() {
        searchText = ""
        selectedFilter = .all
    }
}

enum PlantFilter: String, CaseIterable {
    case all = "Все"
    case needsWatering = "К поливу"
    case healthy = "Здоровые"
    case recent = "Недавние"
}

struct PlantListRowView: View {
    @EnvironmentObject private var plantStore: PlantStore
    let plant: Plant

    var body: some View {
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

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: AppImages.leafIcon)
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("Нет растений")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Добавьте свое первое растение, чтобы начать отслеживать его уход")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            NavigationLink(destination: PlantEditorView()) {
                Text("Добавить растение")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.green)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
#Preview {
    PlantsListView()
        .fixturePreview()
}
#endif
