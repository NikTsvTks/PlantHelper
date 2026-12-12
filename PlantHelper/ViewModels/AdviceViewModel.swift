import Combine
import Foundation

@MainActor
final class AdviceViewModel: ObservableObject {
    @Published var question = ""
    @Published private(set) var adviceData: AIAdviceData?
    @Published private(set) var isLoading = false
    @Published var issue: AppError?

    private let service: any AIServiceProtocol
    private var generation = UUID()

    init(service: any AIServiceProtocol) { self.service = service }

    var canGetAdvice: Bool { !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var advice: String { adviceData?.advice ?? "" }
    var hasAdvice: Bool { !advice.isEmpty }

    func getAdvice(for plant: Plant? = nil) async {
        let prompt = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !Task.isCancelled else { return }
        let request = UUID()
        generation = request
        isLoading = true
        adviceData = nil
        issue = nil
        defer { if generation == request { isLoading = false } }

        do {
            let response = if let plant {
                try await service.getPlantAdvice(AIPlantAdviceRequest(
                    plantName: plant.name, species: plant.species, wateringFrequency: plant.wateringFrequency.rawValue,
                    location: plant.location, question: prompt
                ))
            } else {
                try await service.getGeneralAdvice(AIGeneralAdviceRequest(topic: "Уход за растениями", question: prompt))
            }
            guard generation == request, !Task.isCancelled else { return }
            adviceData = response.data
        } catch {
            if generation == request, !Task.isCancelled { issue = ErrorHandler.classify(error) }
        }
    }
}
