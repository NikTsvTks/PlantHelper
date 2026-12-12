import Foundation
import OSLog
import SwiftUI

enum AppError: LocalizedError, Equatable, Sendable {
    case validation(String), network(String)
    case authentication, forbidden, missing, server, data, storage, configuration, busy, unknown

    var errorDescription: String? {
        switch self {
        case .validation(let message), .network(let message): message
        case .authentication: "Проверьте данные для входа или войдите снова."
        case .forbidden: "У вас нет доступа к этому действию."
        case .missing: "Запрошенные данные больше недоступны."
        case .server: "Сервер не смог обработать запрос. Попробуйте позже."
        case .data: "Не удалось прочитать данные сервера."
        case .storage: "Не удалось выполнить операцию с данными на этом устройстве."
        case .configuration: "Адрес сервера не настроен или недоступен для этой сборки."
        case .busy: "Дождитесь окончания текущей операции."
        case .unknown: "Не удалось выполнить действие. Попробуйте снова."
        }
    }
}

func isCancellation(_ error: Error) -> Bool {
    error is CancellationError || (error as? URLError)?.code == .cancelled
}

enum ErrorHandler {
    static func classify(_ error: Error) -> AppError? {
        if isCancellation(error) { return nil }
        if let error = error as? AppError { return error }
        if error is TokenStorageError { return .storage }

        switch error as? NetworkError {
        case .configuration: return .configuration
        case .invalidRequest: return .validation("Проверьте введённые данные.")
        case .transport(.notConnectedToInternet), .transport(.networkConnectionLost):
            return .network("Нет подключения к интернету.")
        case .transport(.timedOut): return .network("Сервер не ответил вовремя. Попробуйте снова.")
        case .transport: return .network("Не удалось подключиться к серверу.")
        case .invalidResponse, .decoding: return .data
        case .http(400), .http(422), .rejected:
            return .validation("Сервер отклонил запрос. Проверьте введённые данные.")
        case .http(401): return .authentication
        case .http(403): return .forbidden
        case .http(404): return .missing
        case .http: return .server
        case nil:
            AppLog.application.error("Unclassified application error")
            return .unknown
        }
    }
}

extension View {
    func appErrorAlert(_ error: Binding<AppError?>) -> some View {
        alert(
            "Ошибка",
            isPresented: Binding(get: { error.wrappedValue != nil }, set: { if !$0 { error.wrappedValue = nil } }),
            presenting: error.wrappedValue
        ) { _ in
            Button("OK", role: .cancel) { error.wrappedValue = nil }
        } message: { item in
            Text(item.localizedDescription)
        }
    }
}
