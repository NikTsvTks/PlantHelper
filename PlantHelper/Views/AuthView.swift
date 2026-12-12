import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var app: AppContainer
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var email = ""
    @State private var password = ""
    @State private var isLogin = true
    @State private var issue: AppError?
    @State private var recover = false
    @State private var request: UUID?

    private var switchModeTitle: LocalizedStringKey {
        if dynamicTypeSize.isAccessibilitySize {
            return isLogin ? "Создать аккаунт" : "Перейти ко входу"
        }
        return isLogin ? "Нет аккаунта? Зарегистрируйтесь" : "Уже есть аккаунт? Войдите"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 16) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.green)
                            .accessibilityHidden(true)
                        Text("PlantHelper").font(.largeTitle.bold())
                        Text(isLogin ? "Войдите в свой аккаунт" : "Создайте новый аккаунт")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)

                    VStack(spacing: 16) {
                        TextField("Email", text: $email)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        SecureField("Пароль", text: $password)
                            .textFieldStyle(.roundedBorder)
                            .textContentType(isLogin ? .password : .newPassword)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        Button { request = UUID() } label: {
                            HStack {
                                if app.busy { ProgressView().tint(.white) }
                                Text(isLogin ? "Войти" : "Зарегистрироваться")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundStyle(.white)
                            .clipShape(.rect(cornerRadius: 10))
                        }
                        .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                    }
                    .disabled(app.busy)

                    Button(switchModeTitle) { isLogin.toggle() }
                        .multilineTextAlignment(.center)
                        .disabled(app.busy)

                    if isLogin {
                        Button("Забыли пароль?") { recover = true }.font(.footnote).disabled(app.busy)
                    }

                    if let message = app.sessionError?.errorDescription {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                        if app.sessionError == .storage {
                            Button("Проверить хранилище повторно") { Task { await app.retryStorage() } }
                                .disabled(app.busy)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .appErrorAlert($issue)
        .sheet(isPresented: $recover) { ForgotPasswordView(email: $email, auth: app.auth) }
        .task(id: request) {
            guard request != nil else { return }
            do {
                try await app.authenticate(email: email, password: password, register: !isLogin)
            } catch {
                issue = ErrorHandler.classify(error)
            }
        }
    }
}

#if DEBUG
#Preview { ContentView(app: .fixtures()) }
#endif
