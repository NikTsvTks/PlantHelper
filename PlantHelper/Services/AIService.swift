import Foundation

protocol AIServiceProtocol: Sendable {
    func getPlantAdvice(_ request: AIPlantAdviceRequest) async throws -> AIAdviceResponse
    func getGeneralAdvice(_ request: AIGeneralAdviceRequest) async throws -> AIAdviceResponse
    func getAIHistory(limit: Int, offset: Int) async throws -> AIHistoryResponse
}

struct AIService: AIServiceProtocol {
    let client: any HTTPClientProtocol

    func getPlantAdvice(_ request: AIPlantAdviceRequest) async throws -> AIAdviceResponse {
        try await advice(at: "plant-advice", question: request.question, body: request)
    }

    func getGeneralAdvice(_ request: AIGeneralAdviceRequest) async throws -> AIAdviceResponse {
        try await advice(at: "general-advice", question: request.question, body: request)
    }

    func getAIHistory(limit: Int, offset: Int) async throws -> AIHistoryResponse {
        let response: AIHistoryResponse = try await client.send(Endpoint(["api", "ai", "history"], query: [
            URLQueryItem(name: "limit", value: String(min(max(1, limit), 100))),
            URLQueryItem(name: "offset", value: String(max(0, offset)))
        ]))
        guard response.success else { throw NetworkError.rejected }
        return response
    }

    private func advice<Body: Encodable>(
        at path: String, question: String, body: Body
    ) async throws -> AIAdviceResponse {
        guard !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AppError.validation("Введите вопрос.")
        }
        let response: AIAdviceResponse = try await client.send(Endpoint(["api", "ai", path], .post), body: body)
        guard response.success else { throw NetworkError.rejected }
        return response
    }
}
