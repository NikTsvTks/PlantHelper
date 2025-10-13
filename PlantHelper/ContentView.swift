//
//  ContentView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var plantStore = PlantStore()
    @StateObject private var apiService = APIService.shared
    
    var body: some View {
        Group {
            if apiService.isAuthenticated {
                TabView {
                    HomeView()
                        .tabItem {
                            Image(systemName: "house.fill")
                            Text("Главная")
                        }
                    
                    PlantsListView()
                        .tabItem {
                            Image(systemName: "leaf.fill")
                            Text("Растения")
                        }
                    
                    CalendarView()
                        .tabItem {
                            Image(systemName: "calendar")
                            Text("Календарь")
                        }
                    
                    SettingsView()
                        .tabItem {
                            Image(systemName: "gearshape.fill")
                            Text("Настройки")
                        }
                }
                .environmentObject(plantStore)
                .accentColor(AppTheme.primaryColor)
                .onAppear {
                    Task {
                        await plantStore.syncWithAPI()
                    }
                }
            } else {
                AuthView()
            }
        }
    }
}

#Preview {
    ContentView()
}
