import SwiftUI

struct PlantEditorView: View {
    @EnvironmentObject private var store: PlantStore
    @Environment(\.dismiss) private var dismiss
    private let original: Plant?
    @State private var draft: Plant
    @State private var photo: Data?
    @State private var loadingPhoto = false
    @State private var saving = false
    @State private var request: UUID?
    @State private var issue: AppError?

    init(plant: Plant? = nil) {
        original = plant
        _draft = State(initialValue: plant ?? Plant(name: "", species: ""))
    }

    private var isValid: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !draft.species.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section("Основная информация") {
                TextField("Название растения", text: $draft.name)
                TextField("Вид/сорт", text: $draft.species)
                TextField("Местоположение", text: $draft.location)
            }

            Section("Уход") {
                Picker("Частота полива", selection: $draft.wateringFrequency) {
                    ForEach(WateringFrequency.allCases, id: \.self) { frequency in
                        Text(frequency.rawValue).tag(frequency)
                    }
                }
                if original != nil { Toggle("Растение здоровое", isOn: $draft.isHealthy) }
            }

            Section("Дополнительно") {
                TextField("Заметки", text: $draft.notes, axis: .vertical).lineLimit(3...6)
            }

            Section("Фотография") {
                PlantPhotoPicker(data: $photo, loading: $loadingPhoto, existing: original)
            }
        }
        .disabled(saving)
        .navigationTitle(original == nil ? "Новое растение" : "Изменить растение")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Отмена") { dismiss() }.disabled(saving)
            }
            ToolbarItem(placement: .confirmationAction) {
                if saving {
                    ProgressView().accessibilityLabel("Сохранение")
                } else {
                    Button("Сохранить") { request = UUID() }
                        .disabled(!isValid || loadingPhoto || store.isMutating)
                }
            }
        }
        .appErrorAlert($issue)
        .task(id: request) {
            guard request != nil else { return }
            saving = true
            defer { saving = false }
            var plant = draft
            plant.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
            plant.species = draft.species.trimmingCharacters(in: .whitespacesAndNewlines)
            do {
                if original == nil {
                    try await store.addPlant(plant, photo: photo)
                } else {
                    try await store.updatePlant(plant, photo: photo)
                }
                dismiss()
            } catch {
                issue = ErrorHandler.classify(error)
            }
        }
    }
}
