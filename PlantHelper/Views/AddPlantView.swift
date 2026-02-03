//
//  AddPlantView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct AddPlantView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @Environment(\.presentationMode) private var presentationMode
    
    @State private var name = ""
    @State private var species = ""
    @State private var location = ""
    @State private var notes = ""
    @State private var wateringFrequency: WateringFrequency = .weekly
    @State private var showingImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false
    
    private var isFormValid: Bool {
        !name.isEmpty && !species.isEmpty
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
                }
                
                Section(header: Text("Дополнительно")) {
                    TextField("Заметки", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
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
                            } else {
                                Image(systemName: "camera")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                    .frame(width: 60, height: 60)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            
                            Text(selectedImage == nil ? "Добавить фото" : "Изменить фото")
                                .foregroundColor(.blue)
                            
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Новое растение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        Task {
                            await savePlant()
                        }
                    }
                    .disabled(!isFormValid || isSaving)
                }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(selectedImage: $selectedImage)
            }
            .alert("Ошибка", isPresented: $showingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func savePlant() async {
        isSaving = true
        
        do {
            var newPlant = Plant(
                name: name,
                species: species,
                wateringFrequency: wateringFrequency,
                notes: notes,
                location: location
            )
            
            // Сохраняем изображение, если оно выбрано
            if let selectedImage = selectedImage {
                if let imageName = ImageManager.shared.saveImage(selectedImage, for: newPlant.id) {
                    newPlant.imageName = imageName
                }
            }
            
            try await plantStore.addPlant(newPlant)
            await MainActor.run {
                presentationMode.wrappedValue.dismiss()
            }
        } catch {
            await MainActor.run {
                errorMessage = "Ошибка при добавлении растения: \(error.localizedDescription)"
                showingError = true
            }
        }
        
        await MainActor.run {
            isSaving = false
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.presentationMode) private var presentationMode
    @Binding var selectedImage: UIImage?
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

#Preview {
    AddPlantView()
        .environmentObject(PlantStore())
}
