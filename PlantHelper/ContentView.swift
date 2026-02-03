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
        ZStack {
            mainTabs
                .opacity(apiService.isAuthenticated ? 1 : 0)
                .allowsHitTesting(apiService.isAuthenticated)
            
            authView
                .opacity(apiService.isAuthenticated ? 0 : 1)
                .allowsHitTesting(!apiService.isAuthenticated)
        }
    }
    
    private var mainTabs: some View {
        TabView {
            HomeView()
                .tabItem {
                    Image(systemName: AppImages.houseIcon)
                    Text(AppStrings.home)
                }
            
            PlantsListView()
                .tabItem {
                    Image(systemName: AppImages.leafIcon)
                    Text(AppStrings.plants)
                }
            
            CalendarView()
                .tabItem {
                    Image(systemName: AppImages.calendarIcon)
                    Text(AppStrings.calendar)
                }
            
            AIChatView()
                .tabItem {
                    Image(systemName: AppImages.brainIcon)
                    Text(AppStrings.aiAssistant)
                }
            
            SettingsView()
                .tabItem {
                    Image(systemName: AppImages.settingsIcon)
                    Text(AppStrings.settings)
                }
        }
        .environmentObject(plantStore)
        .accentColor(AppColors.primary)
        .onAppear {
            Task {
                await plantStore.syncWithAPI()
            }
        }
    }
    
    private var authView: some View {
        AuthView()
    }
}

#Preview {
    ContentView()
}
