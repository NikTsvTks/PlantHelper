import SwiftUI

extension EnvironmentValues {
    @Entry var aiService: (any AIServiceProtocol)? = nil
    @Entry var plantFiles: (any PlantFilesProtocol)? = nil
}

struct ContentView: View {
    @ObservedObject var app: AppContainer

    var body: some View {
        Group {
            if let session = app.session {
                SessionTabs(session: session, plants: session.plants).id(session.id)
            } else {
                AuthView()
            }
        }
        .environmentObject(app)
        .task { app.restore() }
    }
}

private struct SessionTabs: View {
    let session: AppSession
    @ObservedObject var plants: PlantStore
    @State private var retry = UUID()

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label(AppStrings.home, systemImage: AppImages.houseIcon) }
            PlantsListView()
                .tabItem { Label(AppStrings.plants, systemImage: AppImages.leafIcon) }
            CalendarView()
                .tabItem { Label(AppStrings.calendar, systemImage: AppImages.calendarIcon) }
            AIChatView(apiService: session.ai)
                .tabItem { Label(AppStrings.aiAssistant, systemImage: AppImages.brainIcon) }
            SettingsView()
                .tabItem { Label(AppStrings.settings, systemImage: AppImages.settingsIcon) }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if case .failed(let issue) = plants.phase, !plants.plants.isEmpty {
                VStack {
                    Text(issue.localizedDescription)
                    Button("Обновить растения") { retry = UUID() }
                }
                .font(.footnote)
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(.regularMaterial)
            } else if plants.localStorageFailed {
                Text("Не удалось обновить локальное хранилище.")
                    .font(.footnote)
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(.regularMaterial)
            }
        }
        .tint(AppColors.primary)
        .environmentObject(plants)
        .environment(\.plantFiles, plants.files)
        .environment(\.aiService, session.ai)
        .task(id: retry) { await plants.refresh() }
        .appErrorAlert($plants.mutationError)
    }
}

#if DEBUG
#Preview { ContentView(app: .fixtures()) }
#endif
