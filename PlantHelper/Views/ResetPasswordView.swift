import SwiftUI

struct ResetPasswordView: View {
    let auth: any AuthenticationServiceProtocol
    let onSuccess: () -> Void
    @State private var token = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var request: UUID?
    @State private var busy = false
    @State private var issue: AppError?
    @State private var success = false

    private var canReset: Bool {
        !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && password.count >= 6 && password == confirmation
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "lock.rotation")
                    .font(.system(size: 60)).foregroundStyle(.green).accessibilityHidden(true)
                Text("Сброс пароля").font(.largeTitle.bold())
                Text("Введите токен из письма и новый пароль").foregroundStyle(.secondary)
                TextField("Токен", text: $token)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Новый пароль", text: $password)
                    .textContentType(.newPassword)
                SecureField("Подтвердите пароль", text: $confirmation)
                    .textContentType(.newPassword)

                Button { request = UUID() } label: {
                    HStack {
                        if busy { ProgressView() }
                        Text("Сбросить пароль")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(!canReset)
            }
            .textFieldStyle(.roundedBorder)
            .padding(24)
            .multilineTextAlignment(.center)
            .disabled(busy)
        }
        .appErrorAlert($issue)
        .alert("Пароль изменён", isPresented: $success) {
            Button("OK", action: onSuccess)
        }
        .task(id: request) {
            guard request != nil, canReset else { return }
            busy = true
            defer { busy = false }
            do {
                _ = try await auth.resetPassword(
                    token: token.trimmingCharacters(in: .whitespacesAndNewlines), password: password
                )
                try Task.checkCancellation()
                success = true
            } catch {
                issue = ErrorHandler.classify(error)
            }
        }
    }
}
