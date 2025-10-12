//
//  ModernButton.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct ModernButton: View {
    let title: String
    let icon: String?
    let style: ButtonStyle
    let action: () -> Void
    
    enum ButtonStyle {
        case primary
        case secondary
        case success
        case warning
        case danger
    }
    
    init(_ title: String, icon: String? = nil, style: ButtonStyle = .primary, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .medium))
                }
                
                Text(title)
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundColor(foregroundColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(backgroundColor)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary:
            return .blue
        case .secondary:
            return Color(.systemGray6)
        case .success:
            return .green
        case .warning:
            return .orange
        case .danger:
            return .red
        }
    }
    
    private var foregroundColor: Color {
        switch style {
        case .primary, .success, .warning, .danger:
            return .white
        case .secondary:
            return .primary
        }
    }
    
    private var borderColor: Color {
        switch style {
        case .primary, .success, .warning, .danger:
            return .clear
        case .secondary:
            return Color(.systemGray4)
        }
    }
}

struct FloatingActionButton: View {
    let icon: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 56, height: 56)
                .background(Color.blue)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct IconButton: View {
    let icon: String
    let color: Color
    let size: CGFloat
    let action: () -> Void
    
    init(icon: String, color: Color = .blue, size: CGFloat = 24, action: @escaping () -> Void) {
        self.icon = icon
        self.color = color
        self.size = size
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size, weight: .medium))
                .foregroundColor(color)
                .frame(width: size + 16, height: size + 16)
                .background(color.opacity(0.1))
                .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    VStack(spacing: 16) {
        ModernButton("Основная кнопка", icon: "plus", style: .primary) { }
        ModernButton("Вторичная кнопка", icon: "gear", style: .secondary) { }
        ModernButton("Успех", icon: "checkmark", style: .success) { }
        ModernButton("Предупреждение", icon: "exclamationmark", style: .warning) { }
        ModernButton("Опасность", icon: "trash", style: .danger) { }
        
        HStack {
            FloatingActionButton(icon: "plus") { }
            IconButton(icon: "heart.fill", color: .red) { }
            IconButton(icon: "star.fill", color: .yellow) { }
        }
    }
    .padding()
}
