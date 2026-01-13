//
//  AuthView.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

struct AuthView: View {
    @StateObject private var apiService = APIService.shared
    @State private var email = ""
    @State private var password = ""
    @State private var isLogin = true
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var showForgotPassword = false
    
    // Функция для проверки, что строка содержит только английские символы
    private func containsOnlyEnglish(_ text: String) -> Bool {
        let englishRegex = "^[a-zA-Z0-9@._-]*$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", englishRegex)
        return predicate.evaluate(with: text)
    }
    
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
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.green)
                    
                    Text("PlantHelper")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text(isLogin ? "Войдите в свой аккаунт" : "Создайте новый аккаунт")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)
                
                // Form
                VStack(spacing: 16) {
                    TextField("Email", text: $email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .onChange(of: email) { _, newValue in
                            email = filterEnglishInput(newValue)
                        }
                    
                    SecureField("Пароль", text: $password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .onChange(of: password) { _, newValue in
                            password = filterEnglishInput(newValue)
                        }
                    
                    Button(action: handleAuth) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text(isLogin ? "Войти" : "Зарегистрироваться")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(isLoading || email.isEmpty || password.isEmpty)
                }
                .padding(.horizontal, 24)
                
                // Toggle Auth Mode
                Button(action: {
                    isLogin.toggle()
                    errorMessage = ""
                }) {
                    Text(isLogin ? "Нет аккаунта? Зарегистрируйтесь" : "Уже есть аккаунт? Войдите")
                        .foregroundColor(.blue)
                }
                
                // Forgot Password (only show on login screen)
                if isLogin {
                    Button(action: {
                        showForgotPassword = true
                    }) {
                        Text("Забыли пароль?")
                            .foregroundColor(.blue)
                            .font(.footnote)
                    }
                }
                
                Spacer()
            }
            .navigationBarHidden(true)
            .alert("Ошибка", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
            .sheet(isPresented: $showForgotPassword) {
                ForgotPasswordView(email: $email)
            }
        }
    }
    
    private func handleAuth() {
        isLoading = true
        errorMessage = ""
        
        Task {
            do {
                if isLogin {
                    let _ = try await apiService.login(email: email, password: password)
                } else {    
                    let _ = try await apiService.register(email: email, password: password)
                }
                
                await MainActor.run {
                    isLoading = false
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

struct AuthView_Previews: PreviewProvider {
    static var previews: some View {
        AuthView()
    }
}
