import CoreTransferable
import OSLog
import PhotosUI
import SwiftUI

struct PlantImageView: View {
    @Environment(\.plantFiles) private var files
    let plant: Plant
    @State private var image: UIImage?
    @State private var loadedName: String?

    var body: some View {
        Group {
            if let image, loadedName == plant.imageName {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "leaf.fill")
                    .font(.largeTitle)
                    .foregroundStyle(plant.isHealthy ? .green : .red)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background((plant.isHealthy ? Color.green : Color.red).opacity(0.1))
            }
        }
        .accessibilityHidden(true)
        .task(id: plant.imageName) {
            image = nil
            let name = plant.imageName
            loadedName = name
            guard let name, let files else { return }
            do {
                let data = try await files.photo(named: name)
                try Task.checkCancellation()
                image = data.flatMap(UIImage.init(data:))
            } catch {
                if !isCancellation(error) { AppLog.persistence.error("Photo read failed") }
            }
        }
    }
}

struct PlantPhotoPicker: View {
    @Binding var data: Data?
    @Binding var loading: Bool
    let existing: Plant?
    @State private var selection: PhotosPickerItem?
    @State private var issue: AppError?

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill().frame(width: 60, height: 60).clipped()
                } else if let existing, existing.imageName != nil {
                    PlantImageView(plant: existing).frame(width: 60, height: 60).clipped()
                }
                let title = data == nil && existing?.imageName == nil ? "Добавить фото" : "Изменить фото"
                PhotosPicker(selection: $selection, matching: .images) {
                    Label(title, systemImage: "camera")
                }
            }
            if loading { ProgressView("Загрузка фото…") }
            if let issue { Text(issue.localizedDescription).font(.footnote) }
        }
        .task(id: selection) {
            guard let selection else { return }
            loading = true
            issue = nil
            defer { if selection == self.selection { loading = false } }
            do {
                guard let photo = try await selection.loadTransferable(type: PreparedPhoto.self) else {
                    throw AppError.validation("Не удалось прочитать фотографию.")
                }
                try Task.checkCancellation()
                if selection == self.selection { data = photo.data }
            } catch {
                if selection == self.selection { issue = ErrorHandler.classify(error) }
            }
        }
    }
}

private struct PreparedPhoto: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { received in
            PreparedPhoto(data: try await PhotoProcessor.prepare(file: received.file))
        }
    }
}
