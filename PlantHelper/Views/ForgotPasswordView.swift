//
//  ForgotPasswordView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct ForgotPasswordView: View {
    @StateObject private var apiService = APIService.shared
    @Binding var email: String
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var showSuccess = false
    @State private var navigateToReset = false
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Logo and Title
                VStack(spacing: 16) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("Восстановление пароля")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Введите email, указанный при регистрации")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                
                // Form
                VStack(spacing: 16) {
                    TextField("Email", text: $email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disabled(isLoading)
                    
                    Button(action: handleForgotPassword) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text("Отправить")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(isLoading || email.isEmpty)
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
                    navigateToReset = true
                }
            } message: {
                Text("Инструкции по восстановлению пароля отправлены на указанный email")
            }
            .background(
                NavigationLink(
                    destination: ResetPasswordView(email: email, onSuccess: {
                        dismiss()
                    }),
                    isActive: $navigateToReset
                ) {
                    EmptyView()
                }
            )
        }
    }
    
    private func handleForgotPassword() {
        isLoading = true
        errorMessage = ""
        
        Task {
            do {
                let response = try await apiService.forgotPassword(email: email)
                
                await MainActor.run {
                    isLoading = false
                    if response.success {
                        // Сохраняем токен для использования на следующем экране
                        print("✅ [ForgotPassword] Token received: \(response.token)")
                        print("✅ [ForgotPassword] Expires at: \(response.expiresAt)")
                        showSuccess = true
                    } else {
                        errorMessage = "Не удалось отправить запрос на восстановление пароля"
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

struct ForgotPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ForgotPasswordView(email: .constant("test@example.com"))
    }
}

