import Foundation

/// 도감 검색. 띄어 쓴 낱말이 모두 어딘가에 들어 있어야 맞는 것으로 본다.
public enum NodeSearch {
    public struct Results: Equatable, Sendable {
        public var active: [Node]
        public var gone: [Node]

        public var isEmpty: Bool { active.isEmpty && gone.isEmpty }
    }

    /// 앞뒤 공백을 떼고 중간의 연속 공백을 한 칸으로 줄인다.
    public static func normalized(_ query: String) -> String {
        query.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// 활성과 퇴장을 나눠 돌려준다. 각각 이름이 맞은 것 먼저, 그다음 도감번호순.
    /// 빈 검색어는 아무것도 찾지 않는다.
    public static func results(for query: String, in catalog: Catalog) -> Results {
        let terms = query.split(whereSeparator: \.isWhitespace).map { key(String($0)) }
        guard !terms.isEmpty else { return Results(active: [], gone: []) }
        return Results(active: ranked(catalog.active, terms), gone: ranked(catalog.gone, terms))
    }

    private static func ranked(_ nodes: [Node], _ terms: [String]) -> [Node] {
        var nameHits: [Node] = []
        var otherHits: [Node] = []
        for node in nodes {
            let names = [node.label ?? "", node.labelAI]
            let others = [node.category.displayName, node.activity ?? "", node.note]
            if matches(terms, names) {
                nameHits.append(node)
            } else if matches(terms, names + others) {
                otherHits.append(node)
            }
        }
        return nameHits + otherHits
    }

    private static func matches(_ terms: [String], _ fields: [String]) -> Bool {
        let keys = fields.map(key)
        return terms.allSatisfy { term in keys.contains { $0.contains(term) } }
    }

    /// 한국어는 띄어쓰기가 들쭉날쭉해서("노트북거치대") 공백을 빼고 비교한다.
    static func key(_ text: String) -> String {
        String(text.lowercased().filter { !$0.isWhitespace })
    }
}
