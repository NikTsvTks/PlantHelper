//
//  PlantDetailView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct PlantDetailView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @Environment(\.aiService) private var aiService
    private let plantID: UUID
    @State private var editing = false
    @State private var waterRequest: UUID?
    @State private var isWatering = false

    init(plant: Plant) { plantID = plant.id }

    var body: some View {
        if let plant = plantStore.plants.first(where: { $0.id == plantID }) {
            details(for: plant)
        } else {
            ContentUnavailableView("Растение недоступно", systemImage: "leaf")
        }
    }

    private func details(for plant: Plant) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Заголовок с фото
                PlantHeaderView(plant: plant)
                
                // Информация о поливе
                WateringInfoView(plant: plant)
                
                // Кнопка полива
                if plant.needsWatering {
                    Button(action: {
                        waterRequest = UUID()
                    }) {
                        HStack {
                            if isWatering {
                                ProgressView()
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "drop.fill")
                            }
                            Text(isWatering ? "Поливаем..." : "Полить растение")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .cornerRadius(10)
                    }
                    .disabled(isWatering || plantStore.isMutating)
                }
                
                // Основная информация
                PlantInfoView(plant: plant)
                
                // Заметки
                if !plant.notes.isEmpty {
                    NotesView(notes: plant.notes)
                }
                
                // История полива
                WateringHistoryView(plant: plant)
                
                // AI Совет
                if let aiService { PlantAdviceSection(plant: plant, apiService: aiService) }
            }
            .padding()
        }
        .navigationTitle(plant.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Изменить") {
                    editing = true
                }
            }
        }
        .sheet(isPresented: $editing) {
            NavigationStack { PlantEditorView(plant: plant) }
        }
        .task(id: waterRequest) {
            guard waterRequest != nil else { return }
            isWatering = true
            defer { isWatering = false }
            do {
                try await plantStore.waterPlant(plant)
            } catch {
                plantStore.report(error)
            }
        }
    }
}

struct PlantHeaderView: View {
    let plant: Plant
    
    var body: some View {
        VStack(spacing: 16) {
            // Фото растения
            PlantImageView(plant: plant)
                .frame(width: 120, height: 120)
                .clipShape(Circle())
            
            VStack(spacing: 8) {
                Text(plant.name)
                    .font(.title)
                    .fontWeight(.bold)
                
                Text(plant.species)
                    .font(.title2)
                    .foregroundColor(.secondary)
                
                if !plant.location.isEmpty {
                    Label(plant.location, systemImage: "location")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            // Статус полива
            if plant.needsWatering {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Требует полива")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Следующий полив через \(plant.daysUntilNextWatering) дн.")
                        .font(.subheadline)
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct WateringInfoView: View {
    let plant: Plant
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "drop.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Информация о поливе")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            VStack(spacing: 8) {
                InfoRowView(
                    title: "Частота полива",
                    value: plant.wateringFrequency.rawValue
                )
                
                if let lastWatered = plant.lastWatered {
                    InfoRowView(
                        title: "Последний полив",
                        value: lastWatered.formatted(date: .numeric, time: .omitted)
                    )
                } else {
                    InfoRowView(
                        title: "Последний полив",
                        value: "Никогда"
                    )
                }
                
                InfoRowView(
                    title: "Статус",
                    value: plant.needsWatering ? "Требует полива" : "В порядке",
                    valueColor: plant.needsWatering ? .orange : .green
                )
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct PlantInfoView: View {
    let plant: Plant
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Информация о растении")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            VStack(spacing: 8) {
                InfoRowView(
                    title: "Дата добавления",
                    value: plant.dateAdded.formatted(date: .numeric, time: .omitted)
                )
                
                InfoRowView(
                    title: "Состояние",
                    value: plant.isHealthy ? "Здоровое" : "Требует внимания",
                    valueColor: plant.isHealthy ? .green : .red
                )
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct NotesView: View {
    let notes: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "note.text")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Заметки")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            Text(notes)
                .font(.body)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(8)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct WateringHistoryView: View {
    let plant: Plant
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("История полива")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            if let lastWatered = plant.lastWatered {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Последний полив: \(lastWatered.formatted(date: .complete, time: .omitted))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if let next = plant.nextWateringDate(relativeTo: .now, calendar: .current) {
                        Text("Следующий полив: \(next.formatted(date: .complete, time: .omitted))")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            } else {
                Text("Растение еще не поливали")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct InfoRowView: View {
    let title: String
    let value: String
    var valueColor: Color = .primary
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(valueColor)
        }
    }
}

#if DEBUG
#Preview { ContentView(app: .fixtures(signedIn: true)) }
#endif
