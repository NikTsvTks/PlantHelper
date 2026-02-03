//
//  AppConstants.swift
//  PlantHelper
//
//  Created by Никита Цветков on 13/10/2025.
//

import Foundation
import SwiftUI

// MARK: - API Configuration

struct APIConfigConstants {
    static let baseURL = "http://192.168.5.157:3000"
    static let authTokenKey = "auth_token"
    static let userKey = "current_user"
    static let timeout: TimeInterval = 30.0
}
    
// MARK: - App Configuration

struct AppConfig {
    static let appName = "PlantHelper"
    static let version = "1.0.0"
    static let bundleIdentifier = "ru.niktsvtks.PlantHelper"
}

// MARK: - UI Constants

struct UIConstants {
    static let cornerRadius: CGFloat = 12
    static let padding: CGFloat = 16
    static let spacing: CGFloat = 8
    static let buttonHeight: CGFloat = 50
    static let cardSpacing: CGFloat = 12
}

// MARK: - Animation Constants

struct AnimationConstants {
    static let defaultDuration: Double = 0.3
    static let fastDuration: Double = 0.2
    static let slowDuration: Double = 0.5
    static let springResponse: Double = 0.6
    static let springDamping: Double = 0.8
}

// MARK: - Color Constants

struct AppColors {
    static let primary = Color.green
    static let secondary = Color.blue
    static let accent = Color.orange
    static let background = Color(.systemBackground)
    static let cardBackground = Color(.systemGray6)
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    static let success = Color.green
    static let warning = Color.orange
    static let error = Color.red
    static let info = Color.blue
}

// MARK: - Font Constants

struct AppFonts {
    static let largeTitle = Font.largeTitle
    static let title = Font.title
    static let title2 = Font.title2
    static let title3 = Font.title3
    static let headline = Font.headline
    static let subheadline = Font.subheadline
    static let body = Font.body
    static let callout = Font.callout
    static let footnote = Font.footnote
    static let caption = Font.caption
    static let caption2 = Font.caption2
}

// MARK: - Image Constants

struct AppImages {
    static let brainIcon = "brain.head.profile"
    static let houseIcon = "house.fill"
    static let leafIcon = "leaf.fill"
    static let calendarIcon = "calendar"
    static let settingsIcon = "gearshape.fill"
    static let plusIcon = "plus"
    static let waterIcon = "drop.fill"
    static let sunIcon = "sun.max.fill"
    static let heartIcon = "heart.fill"
    static let warningIcon = "exclamationmark.triangle.fill"
    static let checkmarkIcon = "checkmark.circle.fill"
    static let infoIcon = "info.circle.fill"
}

// MARK: - String Constants

struct AppStrings {
    // Navigation
    static let home = "Главная"
    static let plants = "Растения"
    static let calendar = "Календарь"
    static let aiAssistant = "AI Помощник"
    static let settings = "Настройки"
    
    // AI Assistant
    static let aiWelcome = "AI Помощник по растениям"
    static let aiDescription = "Получайте персональные советы по уходу за вашими растениями от искусственного интеллекта"
    static let generalAdvice = "Общие советы"
    static let plantAdvice = "Советы по растению"
    static let getAdvice = "Получить совет"
    static let aiThinking = "AI думает..."
    
    // Plant Management
    static let addPlant = "Добавить растение"
    static let editPlant = "Редактировать растение"
    static let deletePlant = "Удалить растение"
    static let waterPlant = "Полить растение"
    static let needsWatering = "Требует полива"
    static let lastWatered = "Последний полив"
    static let nextWatering = "Следующий полив"
    
    // Common
    static let save = "Сохранить"
    static let cancel = "Отмена"
    static let delete = "Удалить"
    static let edit = "Редактировать"
    static let close = "Закрыть"
    static let ok = "OK"
    static let error = "Ошибка"
    static let success = "Успешно"
    static let loading = "Загрузка..."
    static let retry = "Повторить"
}
