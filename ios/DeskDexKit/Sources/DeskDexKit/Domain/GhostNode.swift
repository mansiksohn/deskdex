import Foundation

extension Node {
    /// 유령 노드: 검색에서 못 찾아 이름만 등록한 물건(design.md "검색").
    /// AI가 본 적이 없어 `labelAI`가 비어 있다는 점이 장면에서 나온 미기록 카드와 다르다.
    public var isGhost: Bool { image == .none && labelAI.isEmpty }
}

extension Catalog {
    /// 퇴장한 물건의 번호도 다시 쓰지 않는다.
    public var nextDexNo: Int {
        ((active + gone).map(\.dexNo).max() ?? 0) + 1
    }

    /// 검색어로 유령 노드를 만든다. 저장은 호출자 몫이다.
    /// 이름이 비었거나 같은 이름의 활성 카드가 이미 있으면 nil.
    public func makeGhost(named query: String, discoveredAt: Date = .now) -> Node? {
        let name = NodeSearch.normalized(query)
        guard !name.isEmpty else { return nil }
        let nameKey = NodeSearch.key(name)
        guard !active.contains(where: { NodeSearch.key($0.displayName) == nameKey }) else { return nil }
        return Node(
            dexNo: nextDexNo,
            kind: .object,
            label: name,
            labelAI: "",
            labelStatus: .confirmed,
            category: .unknown,
            image: .none,
            discoveredAt: discoveredAt
        )
    }
}
