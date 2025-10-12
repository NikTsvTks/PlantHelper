//
//  ColorScheme.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

extension Color {
    // Основные цвета приложения
    static let plantGreen = Color(red: 0.2, green: 0.7, blue: 0.3)
    static let plantLightGreen = Color(red: 0.8, green: 0.95, blue: 0.8)
    static let plantDarkGreen = Color(red: 0.1, green: 0.5, blue: 0.2)
    
    // Цвета для статусов
    static let healthyGreen = Color(red: 0.2, green: 0.8, blue: 0.2)
    static let warningOrange = Color(red: 1.0, green: 0.6, blue: 0.0)
    static let dangerRed = Color(red: 0.9, green: 0.2, blue: 0.2)
    
    // Градиенты
    static let plantGradient = LinearGradient(
        colors: [plantGreen, plantDarkGreen],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let cardGradient = LinearGradient(
        colors: [Color(.systemBackground), Color(.systemGray6)],
        startPoint: .top,
        endPoint: .bottom
    )
}

// Тема приложения
struct AppTheme {
    static let primaryColor = Color.plantGreen
    static let secondaryColor = Color.blue
    static let accentColor = Color.plantGreen
    static let backgroundColor = Color(.systemBackground)
    static let cardBackgroundColor = Color(.systemBackground)
    static let shadowColor = Color.black.opacity(0.1)
    
    // Размеры
    static let cornerRadius: CGFloat = 12
    static let cardPadding: CGFloat = 16
    static let shadowRadius: CGFloat = 4
    
    // Шрифты
    static let titleFont = Font.title.weight(.bold)
    static let headlineFont = Font.headline.weight(.semibold)
    static let bodyFont = Font.body
    static let captionFont = Font.caption
}

// Модификаторы для консистентного дизайна
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(AppTheme.cardPadding)
            .background(AppTheme.cardBackgroundColor)
            .cornerRadius(AppTheme.cornerRadius)
            .shadow(color: AppTheme.shadowColor, radius: AppTheme.shadowRadius, x: 0, y: 2)
    }
}

struct PrimaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(AppTheme.primaryColor)
            .cornerRadius(10)
            .font(.headline.weight(.medium))
    }
}

extension View {
    func cardStyle() -> some View {
        self.modifier(CardModifier())
    }
    
    func primaryButtonStyle() -> some View {
        self.modifier(PrimaryButtonModifier())
    }
}
