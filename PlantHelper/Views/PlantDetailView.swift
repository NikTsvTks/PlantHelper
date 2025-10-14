//
//  PlantDetailView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct PlantDetailView: View {
    let plant: Plant
    @EnvironmentObject var plantStore: PlantStore
    @State private var showingEditView = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isWatering = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Заголовок с фото
                PlantHeaderView(plant: plant)
                
                // Информация о поливе
                WateringInfoView(plant: plant)
                
                // Кнопка полива
                if plant.needsWatering {
                    Button(action: {
                        Task {
                            await waterPlant()
                        }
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
                    .disabled(isWatering)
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
                PlantAdviceSection(plant: plant)
            }
            .padding()
        }
        .navigationTitle(plant.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Изменить") {
                    showingEditView = true
                }
            }
        }
        .sheet(isPresented: $showingEditView) {
            EditPlantView(plant: plant)
        }
        .alert("Ошибка", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    private func waterPlant() async {
        isWatering = true
        
        do {
            try await plantStore.waterPlant(plant)
        } catch {
            await MainActor.run {
                errorMessage = "Ошибка при поливе растения: \(error.localizedDescription)"
                showingError = true
            }
        }
        
        await MainActor.run {
            isWatering = false
        }
    }
}

struct PlantHeaderView: View {
    let plant: Plant
    @EnvironmentObject var plantStore: PlantStore
    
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
                        value: DateFormatter.shortDate.string(from: lastWatered)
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
                    value: DateFormatter.shortDate.string(from: plant.dateAdded)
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
                    Text("Последний полив: \(DateFormatter.fullDate.string(from: lastWatered))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Следующий полив: \(DateFormatter.fullDate.string(from: Calendar.current.date(byAdding: .day, value: plant.wateringFrequency.days, to: lastWatered) ?? Date()))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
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

struct EditPlantView: View {
    let plant: Plant
    @EnvironmentObject var plantStore: PlantStore
    @Environment(\.presentationMode) var presentationMode
    
    @State private var name: String
    @State private var species: String
    @State private var location: String
    @State private var notes: String
    @State private var wateringFrequency: WateringFrequency
    @State private var isHealthy: Bool
    @State private var selectedImage: UIImage?
    @State private var showingImagePicker = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false
    
    init(plant: Plant) {
        self.plant = plant
        self._name = State(initialValue: plant.name)
        self._species = State(initialValue: plant.species)
        self._location = State(initialValue: plant.location)
        self._notes = State(initialValue: plant.notes)
        self._wateringFrequency = State(initialValue: plant.wateringFrequency)
        self._isHealthy = State(initialValue: plant.isHealthy)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основная информация")) {
                    TextField("Название растения", text: $name)
                    TextField("Вид/сорт", text: $species)
                    TextField("Местоположение", text: $location)
                }
                
                Section(header: Text("Уход")) {
                    Picker("Частота полива", selection: $wateringFrequency) {
                        ForEach(WateringFrequency.allCases, id: \.self) { frequency in
                            Text(frequency.rawValue).tag(frequency)
                        }
                    }
                    
                    Toggle("Растение здоровое", isOn: $isHealthy)
                }
                
                Section(header: Text("Фотография")) {
                    Button(action: {
                        showingImagePicker = true
                    }) {
                        HStack {
                            if let selectedImage = selectedImage {
                                Image(uiImage: selectedImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 60, height: 60)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else if let imageName = plant.imageName,
                                      let image = ImageManager.shared.loadImage(named: imageName) {
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 60, height: 60)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Image(systemName: "camera")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                    .frame(width: 60, height: 60)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            
                            Text(selectedImage == nil && plant.imageName == nil ? "Добавить фото" : "Изменить фото")
                                .foregroundColor(.blue)
                            
                            Spacer()
                        }
                    }
                }
                
                Section(header: Text("Дополнительно")) {
                    TextField("Заметки", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Изменить растение")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(selectedImage: $selectedImage)
            }
            .alert("Ошибка", isPresented: $showingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        Task {
                            await saveChanges()
                        }
                    }
                    .disabled(!isFormValid || isSaving)
                }
            }
        }
    }
    
    private var isFormValid: Bool {
        !name.isEmpty && !species.isEmpty
    }
    
    private func saveChanges() async {
        isSaving = true
        
        do {
            var updatedPlant = plant
            updatedPlant.name = name
            updatedPlant.species = species
            updatedPlant.location = location
            updatedPlant.notes = notes
            updatedPlant.wateringFrequency = wateringFrequency
            updatedPlant.isHealthy = isHealthy
            
            // Обновляем изображение, если выбрано новое
            if let selectedImage = selectedImage {
                // Удаляем старое изображение, если оно есть
                if let oldImageName = plant.imageName {
                    ImageManager.shared.deleteImage(named: oldImageName)
                }
                
                // Сохраняем новое изображение
                if let imageName = ImageManager.shared.saveImage(selectedImage, for: plant.id) {
                    updatedPlant.imageName = imageName
                }
            }
            
            try await plantStore.updatePlant(updatedPlant)
            await MainActor.run {
                presentationMode.wrappedValue.dismiss()
            }
        } catch {
            await MainActor.run {
                errorMessage = "Ошибка при обновлении растения: \(error.localizedDescription)"
                showingError = true
            }
        }
        
        await MainActor.run {
            isSaving = false
        }
    }
}

extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter
    }()
    
    static let fullDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter
    }()
}

#Preview {
    PlantDetailView(plant: Plant(name: "Фикус", species: "Ficus benjamina", wateringFrequency: .weekly, notes: "Любит свет", location: "Гостиная"))
        .environmentObject(PlantStore())
}
