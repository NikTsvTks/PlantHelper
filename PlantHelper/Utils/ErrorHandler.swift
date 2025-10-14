import Foundation
import SwiftUI
import Combine

// MARK: - Error Types

enum AppError: LocalizedError, Identifiable {
    case networkError(String)
    case authenticationError(String)
    case validationError(String)
    case decodingError(String)
    case unknownError(String)
    
    var id: String {
        switch self {
        case .networkError(let message):
            return "network_\(message.hashValue)"
        case .authenticationError(let message):
            return "auth_\(message.hashValue)"
        case .validationError(let message):
            return "validation_\(message.hashValue)"
        case .decodingError(let message):
            return "decoding_\(message.hashValue)"
        case .unknownError(let message):
            return "unknown_\(message.hashValue)"
        }
    }
    
    var errorDescription: String? {
        switch self {
        case .networkError(let message):
            return "Ошибка сети: \(message)"
        case .authenticationError(let message):
            return "Ошибка авторизации: \(message)"
        case .validationError(let message):
            return "Ошибка валидации: \(message)"
        case .decodingError(let message):
            return "Ошибка декодирования: \(message)"
        case .unknownError(let message):
            return "Неизвестная ошибка: \(message)"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .networkError:
            return "Проверьте подключение к интернету и попробуйте снова"
        case .authenticationError:
            return "Попробуйте войти в систему заново"
        case .validationError:
            return "Проверьте правильность введенных данных"
        case .decodingError:
            return "Обратитесь в службу поддержки"
        case .unknownError:
            return "Попробуйте перезапустить приложение"
        }
    }
}

// MARK: - Error Handler

@MainActor
class ErrorHandler: ObservableObject {
    @Published var currentError: AppError?
    @Published var showError = false
    
    func handle(_ error: Error) {
        let appError = convertToAppError(error)
        currentError = appError
        showError = true
    }
    
    func handle(_ appError: AppError) {
        currentError = appError
        showError = true
    }
    
    func clearError() {
        currentError = nil
        showError = false
    }
    
    private func convertToAppError(_ error: Error) -> AppError {
        if let apiError = error as? APIError {
            return .networkError(apiError.message)
        } else if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return .networkError("Нет подключения к интернету")
            case .timedOut:
                return .networkError("Превышено время ожидания")
            default:
                return .networkError(urlError.localizedDescription)
            }
        } else if error is DecodingError {
            return .decodingError("Ошибка обработки данных")
        } else {
            return .unknownError(error.localizedDescription)
        }
    }
}

// MARK: - Error Alert View

struct ErrorAlertView: View {
    let error: AppError
    let onDismiss: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(AppColors.error)
            
            Text(error.errorDescription ?? "Произошла ошибка")
                .font(AppFonts.headline)
                .multilineTextAlignment(.center)
            
            if let suggestion = error.recoverySuggestion {
                Text(suggestion)
                    .font(AppFonts.body)
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            Button("OK") {
                onDismiss()
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.primary)
        }
        .padding()
    }
}

// MARK: - Error View Modifier

struct ErrorHandlingModifier: ViewModifier {
    @StateObject private var errorHandler = ErrorHandler()
    
    func body(content: Content) -> some View {
        content
            .environmentObject(errorHandler)
            .alert("Ошибка", isPresented: $errorHandler.showError) {
                Button("OK") {
                    errorHandler.clearError()
                }
            } message: {
                if let error = errorHandler.currentError {
                    Text(error.errorDescription ?? "Произошла неизвестная ошибка")
                }
            }
    }
}

extension View {
    func withErrorHandling() -> some View {
        modifier(ErrorHandlingModifier())
    }
}
