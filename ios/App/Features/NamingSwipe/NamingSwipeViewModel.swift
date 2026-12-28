import Foundation
import Combine
import DeskDexKit

/// `NamingQueue`를 화면에 잇는 얇은 층. 저장은 `onCommit`으로 주입받아 SwiftData를 모른다.
@MainActor
final class NamingSwipeViewModel: ObservableObject, Identifiable {
    @Published private(set) var queue: NamingQueue
    @Published var draftLabel: String = ""
    @Published var draftCategory: NodeCategory = .unknown

    private let onCommit: (Node) -> Void

    init(candidates: [Node], onCommit: @escaping (Node) -> Void) {
        queue = NamingQueue(candidates: candidates)
        self.onCommit = onCommit
        syncDraft()
    }

    var current: Node? { queue.current }
    var remainingCount: Int { queue.remainingCount }
    var isEmpty: Bool { queue.isEmpty }

    /// "맞음". `draftLabel`을 고쳤으면 고친 이름으로 확정된다.
    func confirm() {
        guard let result = queue.confirm(label: draftLabel, category: draftCategory) else { return }
        onCommit(result)
        syncDraft()
    }

    /// "애매하면 나중에".
    func postpone() {
        guard let result = queue.postpone() else { return }
        onCommit(result)
        syncDraft()
    }

    private func syncDraft() {
        draftLabel = queue.current?.labelAI ?? ""
        draftCategory = queue.current?.category ?? .unknown
    }
}
