import SwiftUI

struct ForgotPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var email: String
    let auth: any AuthenticationServiceProtocol
    @State private var request: UUID?
    @State private var busy = false
    @State private var issue: AppError?
    @State private var sent = false
    @State private var reset = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 60)).foregroundStyle(.blue).accessibilityHidden(true)
                    Text("Восстановление пароля").font(.largeTitle.bold())
                    Text("Введите email, указанный при регистрации")
                        .font(.subheadline).foregroundStyle(.secondary)
                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button { request = UUID() } label: {
                        HStack {
                            if busy { ProgressView() }
                            Text("Отправить")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                    .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(24)
                .multilineTextAlignment(.center)
                .disabled(busy)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
            }
            .appErrorAlert($issue)
            .alert("Запрос отправлен", isPresented: $sent) {
                Button("OK") { reset = true }
            } message: {
                Text("Следуйте инструкциям из письма для восстановления пароля.")
            }
            .navigationDestination(isPresented: $reset) {
                ResetPasswordView(auth: auth) { dismiss() }
            }
            .task(id: request) {
                guard request != nil else { return }
                busy = true
                defer { busy = false }
                do {
                    _ = try await auth.forgotPassword(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
                    try Task.checkCancellation()
                    sent = true
                } catch {
                    issue = ErrorHandler.classify(error)
                }
            }
        }
    }
}
