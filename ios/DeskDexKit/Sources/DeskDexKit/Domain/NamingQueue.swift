import Foundation

/// 명명 스와이프의 순수 로직. `confirm`이 "맞음"과 "고쳐서 맞음"을 함께 처리하고
/// (넘긴 텍스트가 `labelAI`와 같은지의 차이뿐), `postpone`이 "나중에"다.
public struct NamingQueue {
    private var queue: [Node]

    /// 이번 세션에서 확정/보류한 개수. "n개 남음"류 UI 피드백용.
    public private(set) var confirmedInSession = 0
    public private(set) var postponedInSession = 0

    /// - Parameter candidates: `status == .active`이고 확정 전인 노드. 필터링은 호출자 몫.
    ///
    /// 순서: 미룬 적 없는 것 → 미룬 것. 각 구간 안에서 needs_input 먼저, 그다음 `dexNo`.
    public init(candidates: [Node]) {
        queue = candidates.sorted { a, b in
            let aDeferred = a.labelStatus == .deferred
            let bDeferred = b.labelStatus == .deferred
            if aDeferred != bDeferred { return bDeferred }
            if a.needsInput != b.needsInput { return a.needsInput }
            return a.dexNo < b.dexNo
        }
    }

    public var current: Node? { queue.first }
    public var remainingCount: Int { queue.count }
    public var isEmpty: Bool { queue.isEmpty }

    /// 현재 항목을 확정한다. 빈 텍스트면 `labelAI`로 저장한다(이름은 필수).
    @discardableResult
    public mutating func confirm(label text: String, category: NodeCategory) -> Node? {
        guard !queue.isEmpty else { return nil }
        var node = queue.removeFirst()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        node.label = trimmed.isEmpty ? node.labelAI : trimmed
        node.category = category
        node.labelStatus = .confirmed
        node.needsInput = false
        confirmedInSession += 1
        return node
    }

    /// "나중에". 큐 맨 뒤로 보낸다. 남은 게 이것뿐이면 다시 `current`가 되므로, 화면은
    /// `remainingCount == 1 && current?.labelStatus == .deferred`로 종료 화면을 띄울 수 있다.
    @discardableResult
    public mutating func postpone() -> Node? {
        guard !queue.isEmpty else { return nil }
        var node = queue.removeFirst()
        node.labelStatus = .deferred
        queue.append(node)
        postponedInSession += 1
        return node
    }
}

/// 명명 완주율(WHY.md v0 성공 판정 1번). 분모에 확정 노드가 들어가 큐와 분리했다.
/// 유령 노드는 장면이 아니라 사용자가 이름부터 적어 만든 것이라 세지 않는다.
public enum NamingCompletion {
    /// `nodes`는 확정된 것을 포함한 전체. 셀 노드가 없으면 nil.
    public static func rate(of nodes: [Node]) -> Double? {
        let active = nodes.filter { $0.status == .active && !$0.isGhost }
        guard !active.isEmpty else { return nil }
        let confirmed = active.filter { $0.labelStatus == .confirmed }.count
        return Double(confirmed) / Double(active.count)
    }
}
