import Foundation
import Testing
@testable import PlantHelper

@MainActor
struct AdviceTests {
    @Test func whitespaceDoesNotStartRequestAndServerErrorsAreSafe() async {
        let service = AIService(client: ClosureClient { _, _ in throw NetworkError.http(500) })
        let model = AdviceViewModel(service: service)
        model.question = " \n "
        await model.getAdvice()
        #expect(model.issue == nil)
        #expect(!model.isLoading)
        model.question = "Как поливать?"
        await model.getAdvice()
        #expect(model.issue == .server)
        #expect(!model.isLoading)
    }

    @Test func cancelledResponseDoesNotReplaceNewAdvice() async throws {
        let gate = Gate<Data>()
        let service = AIService(client: ClosureClient { _, _ in try await gate.wait() })
        let model = AdviceViewModel(service: service)
        model.question = "Первый вопрос"
        let first = Task { await model.getAdvice() }
        let firstID = await gate.nextCall()
        #expect(model.isLoading)

        model.question = "Второй вопрос"
        let second = Task { await model.getAdvice() }
        let secondID = await gate.nextCall()
        await gate.complete(secondID, with: try answer("Новый ответ"))
        await second.value
        first.cancel()
        await gate.complete(firstID, with: try answer("Старый ответ"))
        await first.value
        #expect(model.advice == "Новый ответ")
        #expect(model.issue == nil)
        #expect(!model.isLoading)
    }

    private func answer(_ text: String) throws -> Data {
        try JSONEncoder().encode(AIAdviceResponse(
            success: true, message: "",
            data: AIAdviceData(
                topic: nil, plantName: nil, advice: text, tips: [], warnings: [], nextSteps: [],
                timestamp: "2024-03-09T15:00:00Z", model: nil
            )
        ))
    }
}
