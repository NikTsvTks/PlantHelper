//
//  HomeView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var plantStore: PlantStore
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 16) {
                    // Статистика
                    StatsCardView()
                    
                    // Растения, требующие полива
                    if !plantsNeedingWater.isEmpty {
                        PlantsNeedingWaterView(plants: plantsNeedingWater)
                    }
                    
                    // Последние добавленные растения
                    if !recentPlants.isEmpty {
                        RecentPlantsView(plants: recentPlants)
                    }
                    
                    // Все растения в виде карточек
                    if !plantStore.plants.isEmpty {
                        AllPlantsGridView()
                    }
                }
                .padding()
            }
            .navigationTitle("Мои растения")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: AddPlantView()) {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }
    
    private var plantsNeedingWater: [Plant] {
        plantStore.plants.filter { $0.needsWatering }
    }
    
    private var recentPlants: [Plant] {
        Array(plantStore.plants.sorted { $0.dateAdded > $1.dateAdded }.prefix(3))
    }
}

struct StatsCardView: View {
    @EnvironmentObject var plantStore: PlantStore
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "leaf.fill")
                    .foregroundColor(.green)
                    .font(.title2)
                
                Text("Общая статистика")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            HStack(spacing: 20) {
                StatItemView(
                    title: "Всего растений",
                    value: "\(plantStore.plants.count)",
                    icon: "leaf"
                )
                
                StatItemView(
                    title: "Требуют полива",
                    value: "\(plantsNeedingWater.count)",
                    icon: "drop",
                    color: plantsNeedingWater.count > 0 ? .orange : .green
                )
                
                StatItemView(
                    title: "Здоровые",
                    value: "\(healthyPlants.count)",
                    icon: "heart.fill",
                    color: .green
                )
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var plantsNeedingWater: [Plant] {
        plantStore.plants.filter { $0.needsWatering }
    }
    
    private var healthyPlants: [Plant] {
        plantStore.plants.filter { $0.isHealthy }
    }
}

struct StatItemView: View {
    let title: String
    let value: String
    let icon: String
    var color: Color = .blue
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct PlantsNeedingWaterView: View {
    let plants: [Plant]
    @EnvironmentObject var plantStore: PlantStore
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "drop.fill")
                    .foregroundColor(.orange)
                    .font(.title2)
                
                Text("Требуют полива")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            ForEach(plants) { plant in
                PlantRowView(plant: plant, showWaterButton: true)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct RecentPlantsView: View {
    let plants: [Plant]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Недавно добавленные")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            ForEach(plants) { plant in
                PlantRowView(plant: plant, showWaterButton: false)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct PlantRowView: View {
    let plant: Plant
    let showWaterButton: Bool
    @EnvironmentObject var plantStore: PlantStore
    
    var body: some View {
        HStack {
            // Иконка растения
            Image(systemName: "leaf.fill")
                .foregroundColor(.green)
                .font(.title2)
                .frame(width: 40, height: 40)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(plant.name)
                    .font(.headline)
                    .fontWeight(.medium)
                
                Text(plant.species)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if plant.needsWatering {
                    Text("Требует полива")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .fontWeight(.medium)
                } else {
                    Text("Следующий полив через \(plant.daysUntilNextWatering) дн.")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
            
            Spacer()
            
            if showWaterButton && plant.needsWatering {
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
                        .frame(width: 32, height: 32)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct AllPlantsGridView: View {
    @EnvironmentObject var plantStore: PlantStore
    
    private var adaptiveColumns: [GridItem] {
        [
            GridItem(.flexible()),
            GridItem(.flexible())
        ]
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "grid")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Все растения")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            LazyVGrid(columns: adaptiveColumns, spacing: 8) {
                ForEach(plantStore.plants) { plant in
                    NavigationLink(destination: PlantDetailView(plant: plant)) {
                        CompactPlantCardView(plant: plant)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    HomeView()
        .environmentObject(PlantStore())
}
