import Foundation

/// "아직 있나요?" 확인 큐. 물어볼 카드만 고르고 상태는 바꾸지 않는다. 퇴장은 사용자가 누른다.
public enum DepartureQueue {
    /// 연속 미검출이 이 횟수에 이르면 묻는다(design.md "노드").
    public static let defaultMissedThreshold = 3

    /// 많이 안 보인 것부터, 같으면 도감번호순.
    /// 유령 노드는 이미 못 찾고 있는 물건이라 `missedCount`와 무관하게 묻지 않는다.
    public static func candidates(
        in nodes: [Node], threshold: Int = defaultMissedThreshold
    ) -> [Node] {
        nodes
            .filter { $0.status == .active && !$0.isGhost && $0.missedCount >= threshold }
            .sorted { a, b in
                a.missedCount == b.missedCount ? a.dexNo < b.dexNo : a.missedCount > b.missedCount
            }
    }
}

/// 사용자가 눌렀을 때만 부르는 상태 전이. 번호·이름·메모·이미지는 건드리지 않는다.
extension Node {
    /// "아직 있어요". 다시 처음부터 센다.
    public func confirmedPresent() -> Node {
        var node = self
        node.missedCount = 0
        return node
    }

    /// "퇴장했어요". 이미 퇴장한 카드면 처음 퇴장한 날짜를 지킨다.
    public func departed(at date: Date = .now) -> Node {
        guard status != .gone else { return self }
        var node = self
        node.status = .gone
        node.departedAt = date
        return node
    }

    /// "다시 돌아왔어요".
    public func returned() -> Node {
        var node = self
        node.status = .active
        node.departedAt = nil
        node.missedCount = 0
        return node
    }
}
