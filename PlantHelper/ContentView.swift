//
//  ContentView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var plantStore = PlantStore()
    
    var body: some View {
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
    }
}

#Preview {
    ContentView()
}
