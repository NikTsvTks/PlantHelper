import SwiftUI

struct PlantCollectionStatus<Empty: View>: View {
    @EnvironmentObject private var store: PlantStore
    @State private var retry: UUID?
    @ViewBuilder let empty: () -> Empty

    var body: some View {
        Group {
            switch store.phase {
            case .idle, .loading:
                ProgressView("Загрузка растений…")
            case .loaded:
                empty()
            case .failed(let issue):
                ContentUnavailableView {
                    Label("Растения недоступны", systemImage: "exclamationmark.circle")
                } description: {
                    Text(issue.localizedDescription)
                } actions: {
                    Button("Повторить") { retry = UUID() }
                }
            }
        }
        .task(id: retry) {
            guard retry != nil else { return }
            await store.refresh()
        }
    }
}
