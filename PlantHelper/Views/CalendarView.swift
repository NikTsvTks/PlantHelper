//
//  CalendarView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @State private var selectedDate = Date()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Календарь
                    CalendarComponent(selectedDate: $selectedDate)
                    
                    // Список задач на выбранную дату
                    TasksForDateView(selectedDate: selectedDate)
                }
                .padding()
            }
            .refreshable { await plantStore.refresh() }
            .navigationTitle("Календарь ухода")
        }
    }
}

struct CalendarComponent: View {
    @EnvironmentObject private var plantStore: PlantStore
    @Binding var selectedDate: Date
    
    private let calendar = Calendar.current
    private let locale = Locale(identifier: "ru_RU")
    
    var body: some View {
        VStack(spacing: 16) {
            // Заголовок с месяцем и годом
            HStack {
                Button(action: previousMonth) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .accessibilityLabel("Предыдущий месяц")

                Spacer()

                Text(monthYearString)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: nextMonth) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .accessibilityLabel("Следующий месяц")
            }
            .padding(.horizontal)
            
            // Дни недели
            HStack {
                ForEach(weekdaySymbols, id: \.self) { day in
                    Text(day)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)
            
            // Календарная сетка
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(Array(daysInMonth.enumerated()), id: \.offset) { _, date in
                    if let date {
                        DayView(
                            date: date,
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                            hasTasks: hasTasksForDate(date),
                            isToday: calendar.isDateInToday(date)
                        ) {
                            selectedDate = date
                        }
                    } else {
                        Color.clear
                            .frame(height: 40)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var monthYearString: String {
        selectedDate.formatted(.dateTime.month(.wide).year().locale(locale))
    }
    
    private var weekdaySymbols: [String] {
        ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
    }

    private var daysInMonth: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: selectedDate),
              let firstDayOfMonth = calendar.dateInterval(of: .month, for: selectedDate)?.start
        else { return [] }
        let firstWeekday = calendar.component(.weekday, from: firstDayOfMonth)
        let numberOfDays = range.count
        
        var days: [Date?] = []
        
        // Преобразуем weekday для начала недели с понедельника
        // В Calendar: 1=воскресенье, 2=понедельник, ..., 7=суббота
        // Для понедельника: 1->6, 2->0, 3->1, 4->2, 5->3, 6->4, 7->5
        let mondayBasedWeekday = (firstWeekday + 5) % 7
        
        // Добавляем пустые ячейки для выравнивания с понедельника
        for _ in 0..<mondayBasedWeekday {
            days.append(nil)
        }
        
        // Добавляем дни месяца
        for day in 1...numberOfDays {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDayOfMonth) {
                days.append(date)
            }
        }
        
        return days
    }
    
    private func hasTasksForDate(_ date: Date) -> Bool {
        plantStore.plants.contains { plant in
            plant.isWateringScheduled(on: date, today: .now, calendar: calendar)
        }
    }
    
    private func previousMonth() {
        if let newDate = calendar.date(byAdding: .month, value: -1, to: selectedDate) {
            selectedDate = newDate
        }
    }
    
    private func nextMonth() {
        if let newDate = calendar.date(byAdding: .month, value: 1, to: selectedDate) {
            selectedDate = newDate
        }
    }
}

struct DayView: View {
    let date: Date
    let isSelected: Bool
    let hasTasks: Bool
    let isToday: Bool
    let action: () -> Void
    
    private let calendar = Calendar.current
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 16, weight: isSelected ? .bold : .medium))
                    .foregroundColor(textColor)
                
                if hasTasks {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 6, height: 6)
                }
            }
            .frame(width: 40, height: 40)
            .background(backgroundColor)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityValue(hasTasks ? "Есть задачи" : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    private var textColor: Color {
        if isSelected {
            return .white
        } else if isToday {
            return .blue
        } else {
            return .primary
        }
    }
    
    private var backgroundColor: Color {
        if isSelected {
            return .blue
        } else if isToday {
            return .blue.opacity(0.1)
        } else {
            return .clear
        }
    }
}

struct TasksForDateView: View {
    @EnvironmentObject private var plantStore: PlantStore
    let selectedDate: Date
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(.blue)
                    .font(.title2)
                
                Text("Задачи на \(selectedDate.formatted(.dateTime.day().month(.twoDigits).year().locale(Locale(identifier: "ru_RU"))))")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            .padding(.horizontal)
            
            if tasksForSelectedDate.isEmpty {
                EmptyTasksView()
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(tasksForSelectedDate) { plant in
                        TaskRowView(plant: plant, date: selectedDate)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var tasksForSelectedDate: [Plant] {
        plantStore.plants.filter { plant in
            plant.isWateringScheduled(on: selectedDate, today: .now, calendar: .current)
        }
    }
}

struct TaskRowView: View {
    @EnvironmentObject private var plantStore: PlantStore
    let plant: Plant
    let date: Date
    
    var body: some View {
        HStack {
            Image(systemName: "drop.fill")
                .foregroundColor(.blue)
                .font(.title3)
                .frame(width: 30, height: 30)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(6)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(plant.name)
                    .font(.headline)
                    .fontWeight(.medium)
                
                Text("Полив")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if Calendar.current.isDateInToday(date) {
                Button(action: {
                    Task {
                        do {
                            try await plantStore.waterPlant(plant)
                        } catch {
                            plantStore.report(error)
                        }
                    }
                }) {
                    Text("Выполнено")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.green)
                        .cornerRadius(6)
                }
                .disabled(plantStore.isMutating)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

struct EmptyTasksView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 40))
                .foregroundColor(.green)
            
            Text("Нет задач на этот день")
                .font(.headline)
                .fontWeight(.medium)
            
            Text("Все растения политы вовремя!")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

#if DEBUG
#Preview {
    CalendarView()
        .fixturePreview()
}
#endif
