//
//  PlantsListView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct PlantsListView: View {
    @EnvironmentObject var plantStore: PlantStore
    @State private var searchText = ""
    @State private var selectedFilter: PlantFilter = .all
    
    var body: some View {
        NavigationView {
            VStack {
                // Поиск и фильтры
                SearchAndFilterView(searchText: $searchText, selectedFilter: $selectedFilter)
                
                // Список растений
                if filteredPlants.isEmpty {
                    EmptyStateView()
                } else {
                    List {
                        ForEach(filteredPlants) { plant in
                            NavigationLink(destination: PlantDetailView(plant: plant)) {
                                PlantListRowView(plant: plant)
                            }
                        }
                        .onDelete(perform: deletePlants)
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Все растения")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: AddPlantView()) {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }
    
    private var filteredPlants: [Plant] {
        var plants = plantStore.plants
        
        // Применяем фильтр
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
        
        // Применяем поиск
        if !searchText.isEmpty {
            plants = plants.filter { plant in
                plant.name.localizedCaseInsensitiveContains(searchText) ||
                plant.species.localizedCaseInsensitiveContains(searchText) ||
                plant.location.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return plants
    }
    
    private func deletePlants(offsets: IndexSet) {
        Task {
            for index in offsets {
                let plant = filteredPlants[index]
                do {
                    try await plantStore.deletePlant(plant)
                } catch {
                    print("Failed to delete plant: \(error)")
                }
            }
        }
    }
}

enum PlantFilter: String, CaseIterable {
    case all = "Все"
    case needsWatering = "Требуют полива"
    case healthy = "Здоровые"
    case recent = "Недавние"
}

struct SearchAndFilterView: View {
    @Binding var searchText: String
    @Binding var selectedFilter: PlantFilter
    
    var body: some View {
        VStack(spacing: 12) {
            // Поиск
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                
                TextField("Поиск растений...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            
            // Фильтры
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PlantFilter.allCases, id: \.self) { filter in
                        FilterChipView(
                            title: filter.rawValue,
                            isSelected: selectedFilter == filter
                        ) {
                            selectedFilter = filter
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 8)
    }
}

struct FilterChipView: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}

struct PlantListRowView: View {
    let plant: Plant
    @EnvironmentObject var plantStore: PlantStore
    
    var body: some View {
        HStack {
            // Иконка растения
            PlantImageView(plant: plant)
                .frame(width: 50, height: 50)
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(plant.name)
                    .font(.headline)
                    .fontWeight(.medium)
                
                Text(plant.species)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    if !plant.location.isEmpty {
                        Label(plant.location, systemImage: "location")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    if plant.needsWatering {
                        Label("Полив", systemImage: "drop.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                            .fontWeight(.medium)
                    } else {
                        Text("Через \(plant.daysUntilNextWatering) дн.")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            
            Spacer()
            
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
                    Image(systemName: "drop.fill")
                        .foregroundColor(.white)
                        .font(.title3)
                        .frame(width: 36, height: 36)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "leaf")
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
            
            NavigationLink(destination: AddPlantView()) {
                Text("Добавить растение")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.green)
                    .cornerRadius(10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    PlantsListView()
        .environmentObject(PlantStore())
}
