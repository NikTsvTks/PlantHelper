//
//  ResetPasswordView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct ResetPasswordView: View {
    @StateObject private var apiService = APIService.shared
    let email: String
    let onSuccess: () -> Void
    
    @State private var token = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var showSuccess = false
    
    @Environment(\.dismiss) private var dismiss
    
    // Функция для фильтрации ввода - оставляет только английские символы
    private func filterEnglishInput(_ text: String) -> String {
        return String(text.filter { character in
            let scalar = character.unicodeScalars.first!
            return (scalar >= "a" && scalar <= "z") ||
                   (scalar >= "A" && scalar <= "Z") ||
                   (scalar >= "0" && scalar <= "9") ||
                   character == "@" || character == "." || character == "_" || character == "-"
        })
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Logo and Title
                VStack(spacing: 16) {
                    Image(systemName: "lock.rotation")
                        .font(.system(size: 60))
                        .foregroundColor(.green)
                    
                    Text("Сброс пароля")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Введите токен из письма и новый пароль")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                
                // Form
                VStack(spacing: 16) {
                    TextField("Токен", text: $token)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                        .disabled(isLoading)
                        .onChange(of: token) { _, newValue in
                            token = filterEnglishInput(newValue)
                        }
                    
                    SecureField("Новый пароль", text: $newPassword)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .disabled(isLoading)
                        .onChange(of: newPassword) { _, newValue in
                            newPassword = filterEnglishInput(newValue)
                        }
                    
                    SecureField("Подтвердите пароль", text: $confirmPassword)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .disabled(isLoading)
                        .onChange(of: confirmPassword) { _, newValue in
                            confirmPassword = filterEnglishInput(newValue)
                        }
                    
                    Button(action: handleResetPassword) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text("Сбросить пароль")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isFormValid ? Color.green : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(isLoading || !isFormValid)
                }
                .padding(.horizontal, 24)
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
            }
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
            .alert("Успешно", isPresented: $showSuccess) {
                Button("OK") {
                    // Возвращаемся к экрану авторизации
                    onSuccess()
                }
            } message: {
                Text("Пароль успешно изменен")
            }
        }
    }
    
    private var isFormValid: Bool {
        !token.isEmpty && 
        !newPassword.isEmpty && 
        !confirmPassword.isEmpty &&
        newPassword == confirmPassword &&
        newPassword.count >= 6
    }
    
    private func handleResetPassword() {
        guard isFormValid else {
            errorMessage = "Пароли не совпадают или слишком короткие (минимум 6 символов)"
            showError = true
            return
        }
        
        isLoading = true
        errorMessage = ""
        
        Task {
            do {
                let response = try await apiService.resetPassword(token: token, password: newPassword)
                
                await MainActor.run {
                    isLoading = false
                    if response.success {
                        showSuccess = true
                    } else {
                        errorMessage = response.message
                        showError = true
                    }
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

struct ResetPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ResetPasswordView(email: "test@example.com", onSuccess: {})
    }
}

