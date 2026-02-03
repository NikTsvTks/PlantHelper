//
//  SettingsView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @StateObject private var apiService = APIService.shared
    @State private var showingExportAlert = false
    @State private var showingImportAlert = false
    @State private var showingDeleteAllAlert = false
    
    private var plantsNeedingWater: [Plant] {
        plantStore.plants.filter { $0.needsWatering }
    }
    
    private var healthyPlants: [Plant] {
        plantStore.plants.filter { $0.isHealthy }
    }
    
    var body: some View {
        NavigationView {
            List {
                // Статистика
                Section {
                    StatisticsRowView(
                        title: "Всего растений",
                        value: "\(plantStore.plants.count)",
                        icon: "leaf.fill",
                        color: .green
                    )
                    
                    StatisticsRowView(
                        title: "Требуют полива",
                        value: "\(plantsNeedingWater.count)",
                        icon: "drop.fill",
                        color: plantsNeedingWater.count > 0 ? .orange : .green
                    )
                    
                    StatisticsRowView(
                        title: "Здоровые растения",
                        value: "\(healthyPlants.count)",
                        icon: "heart.fill",
                        color: .green
                    )
                } header: {
                    Text("Статистика")
                }
                
                // Уведомления
                Section {
                    NavigationLink(destination: NotificationSettingsView()) {
                        SettingsRowView(
                            title: "Уведомления",
                            icon: "bell.fill",
                            color: .blue
                        )
                    }
                    
                    NavigationLink(destination: ReminderSettingsView()) {
                        SettingsRowView(
                            title: "Напоминания",
                            icon: "clock.fill",
                            color: .orange
                        )
                    }
                } header: {
                    Text("Уведомления")
                }
                
                // Данные
                Section {
                    Button(action: {
                        showingExportAlert = true
                    }) {
                        SettingsRowView(
                            title: "Экспорт данных",
                            icon: "square.and.arrow.up",
                            color: .blue
                        )
                    }
                    
                    Button(action: {
                        showingImportAlert = true
                    }) {
                        SettingsRowView(
                            title: "Импорт данных",
                            icon: "square.and.arrow.down",
                            color: .green
                        )
                    }
                } header: {
                    Text("Данные")
                }
                
                // О приложении
                Section {
                    NavigationLink(destination: AboutView()) {
                        SettingsRowView(
                            title: "О приложении",
                            icon: "info.circle.fill",
                            color: .blue
                        )
                    }
                    
                    NavigationLink(destination: HelpView()) {
                        SettingsRowView(
                            title: "Помощь",
                            icon: "questionmark.circle.fill",
                            color: .blue
                        )
                    }
                } header: {
                    Text("Информация")
                }
                
                // Аутентификация
                Section {
                    if apiService.isAuthenticated {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Подключено к серверу")
                                .foregroundColor(.green)
                        }
                        
                        Button(action: {
                            apiService.logout()
                        }) {
                            SettingsRowView(
                                title: "Выйти",
                                icon: "arrow.right.square.fill",
                                color: .red
                            )
                        }
                    } else {
                        Text("Не подключено к серверу")
                            .foregroundColor(.orange)
                    }
                } header: {
                    Text("Синхронизация")
                }
                
                // Опасная зона
                Section {
                    Button(action: {
                        showingDeleteAllAlert = true
                    }) {
                        SettingsRowView(
                            title: "Удалить все данные",
                            icon: "trash.fill",
                            color: .red
                        )
                    }
                } header: {
                    Text("Опасная зона")
                } footer: {
                    Text("Это действие нельзя отменить. Все ваши растения и данные будут удалены навсегда.")
                }
            }
            .navigationTitle("Настройки")
        }
        .alert("Экспорт данных", isPresented: $showingExportAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Экспортировать") {
                exportData()
            }
        } message: {
            Text("Экспортировать все данные о растениях в файл?")
        }
        .alert("Импорт данных", isPresented: $showingImportAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Импортировать") {
                importData()
            }
        } message: {
            Text("Импортировать данные из файла? Текущие данные будут заменены.")
        }
        .alert("Удалить все данные", isPresented: $showingDeleteAllAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Удалить", role: .destructive) {
                deleteAllData()
            }
        } message: {
            Text("Вы уверены, что хотите удалить все данные? Это действие нельзя отменить.")
        }
    }
    
    private func exportData() {
        // Реализация экспорта данных
        print("Экспорт данных")
    }
    
    private func importData() {
        // Реализация импорта данных
        print("Импорт данных")
    }
    
    private func deleteAllData() {
        plantStore.plants.removeAll()
    }
}

struct StatisticsRowView: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.1))
                .cornerRadius(6)
            
            Text(title)
                .font(.body)
            
            Spacer()
            
            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(color)
        }
        .padding(.vertical, 4)
    }
}

struct SettingsRowView: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.1))
                .cornerRadius(6)
            
            Text(title)
                .font(.body)
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct NotificationSettingsView: View {
    @State private var wateringReminders = true
    @State private var healthAlerts = true
    @State private var dailyReminders = false
    
    var body: some View {
        List {
            Section {
                Toggle("Напоминания о поливе", isOn: $wateringReminders)
                Toggle("Уведомления о здоровье", isOn: $healthAlerts)
                Toggle("Ежедневные напоминания", isOn: $dailyReminders)
            } header: {
                Text("Типы уведомлений")
            } footer: {
                Text("Получайте уведомления о необходимости полива и ухода за растениями")
            }
        }
        .navigationTitle("Уведомления")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReminderSettingsView: View {
    private let weekdays = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
    
    @State private var reminderTime = Date()
    @State private var reminderDays = Set<Int>()
    
    var body: some View {
        List {
            Section {
                DatePicker("Время напоминания", selection: $reminderTime, displayedComponents: .hourAndMinute)
            } header: {
                Text("Время")
            }
            
            Section {
                ForEach(0..<7, id: \.self) { day in
                    HStack {
                        Text(weekdays[day])
                        Spacer()
                        if reminderDays.contains(day) {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if reminderDays.contains(day) {
                            reminderDays.remove(day)
                        } else {
                            reminderDays.insert(day)
                        }
                    }
                }
            } header: {
                Text("Дни недели")
            }
        }
        .navigationTitle("Напоминания")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AboutView: View {
    var body: some View {
        List {
            Section {
                VStack(spacing: 16) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.green)
                    
                    Text("PlantHelper")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("Версия 1.0.0")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Приложение для учета и ухода за растениями. Отслеживайте полив, здоровье и рост ваших зеленых друзей.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                }
                .padding()
            }
            
            Section {
                Link("Оценить приложение", destination: URL(string: "https://apps.apple.com")!)
                Link("Политика конфиденциальности", destination: URL(string: "https://example.com/privacy")!)
                Link("Условия использования", destination: URL(string: "https://example.com/terms")!)
            } header: {
                Text("Ссылки")
            }
        }
        .navigationTitle("О приложении")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HelpView: View {
    var body: some View {
        List {
            Section {
                NavigationLink("Как добавить растение?") {
                    HelpDetailView(title: "Как добавить растение?", content: "1. Нажмите кнопку '+' в правом верхнем углу\n2. Заполните информацию о растении\n3. Нажмите 'Сохранить'")
                }
                
                NavigationLink("Как настроить напоминания?") {
                    HelpDetailView(title: "Как настроить напоминания?", content: "1. Перейдите в Настройки\n2. Выберите 'Уведомления'\n3. Настройте нужные параметры")
                }
                
                NavigationLink("Как экспортировать данные?") {
                    HelpDetailView(title: "Как экспортировать данные?", content: "1. Перейдите в Настройки\n2. Выберите 'Экспорт данных'\n3. Сохраните файл в удобном месте")
                }
            } header: {
                Text("Часто задаваемые вопросы")
            }
        }
        .navigationTitle("Помощь")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HelpDetailView: View {
    let title: String
    let content: String
    
    var body: some View {
        ScrollView {
            Text(content)
                .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    SettingsView()
        .environmentObject(PlantStore())
}
