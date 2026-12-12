import Combine
import Foundation

@MainActor
final class AIHistoryViewModel: ObservableObject {
    @Published private(set) var historyItems: [AIChatHistoryItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var hasMore = false
    @Published var issue: AppError?
    private let service: any AIServiceProtocol
    private var nextOffset = 0
    private var generation = UUID()

    init(service: any AIServiceProtocol) { self.service = service }

    func refresh() async {
        guard !Task.isCancelled else { return }
        let request = UUID()
        generation = request
        isLoading = true
        isLoadingMore = false
        issue = nil
        defer { if generation == request { isLoading = false } }
        await load(offset: 0, request: request)
    }

    func loadMore() async {
        guard hasMore, !isLoading, !isLoadingMore, !Task.isCancelled else { return }
        let request = generation
        isLoadingMore = true
        issue = nil
        defer { if generation == request { isLoadingMore = false } }
        await load(offset: nextOffset, request: request)
    }

    private func load(offset: Int, request: UUID) async {
        do {
            let page = try await service.getAIHistory(limit: 50, offset: offset).data
            guard generation == request, !Task.isCancelled else { return }
            if offset == 0 { historyItems = [] }
            var seen = Set(historyItems.map(\.id))
            historyItems.append(contentsOf: page.history.filter { seen.insert($0.id).inserted })
            nextOffset = page.pagination.offset + page.history.count
            hasMore = page.pagination.hasMore && nextOffset > offset
        } catch {
            if generation == request, !Task.isCancelled { issue = ErrorHandler.classify(error) }
        }
    }

    static func formattedDate(_ value: String) -> String {
        do {
            return try APIDate.parse(value).formatted(.dateTime.day().month().year().hour().minute())
        } catch {
            return "Дата неизвестна"
        }
    }
}
