import Foundation

/// 공유용 격자에 넣을 카드를 고르고 크기순으로 늘어놓는다(design.md "그리드 내보내기").
public struct GridExport: Equatable, Sendable {
    /// scene-schema §4의 그리드 제외선.
    public static let minimumCropQuality = 0.60

    public enum ExclusionReason: CaseIterable, Equatable, Hashable, Sendable {
        case gone
        /// 실루엣과 유령 노드.
        case noImage
        case lowCropQuality
    }

    public struct Exclusion: Equatable, Sendable {
        public let node: Node
        public let reason: ExclusionReason
    }

    public let nodes: [Node]
    public let excluded: [Exclusion]
    public let layout: GridLayout

    public init(nodes all: [Node]) {
        var included: [Node] = []
        var excluded: [Exclusion] = []
        for node in all.sorted(by: { $0.dexNo < $1.dexNo }) {
            if let reason = Self.exclusionReason(for: node) {
                excluded.append(Exclusion(node: node, reason: reason))
            } else {
                included.append(node)
            }
        }
        nodes = included.sorted(by: Self.isLarger)
        self.excluded = excluded
        layout = GridLayout(count: included.count)
    }

    public func excludedCount(_ reason: ExclusionReason) -> Int {
        excluded.filter { $0.reason == reason }.count
    }

    /// 격자의 행. 마지막 행은 덜 찰 수 있다.
    public var rows: [[Node]] {
        stride(from: 0, to: nodes.count, by: max(layout.columns, 1)).map {
            Array(nodes[$0..<min($0 + layout.columns, nodes.count)])
        }
    }

    /// 표본은 따로 찍은 사진이라 장면의 크롭 품질과 무관하다.
    /// 품질 값이 없는 파생 이미지는 미달로 볼 근거가 없어 넣는다.
    static func exclusionReason(for node: Node) -> ExclusionReason? {
        if node.status == .gone { return .gone }
        switch node.image {
        case .none:
            return .noImage
        case .derived:
            return (node.cropQuality ?? 1) < minimumCropQuality ? .lowCropQuality : nil
        case .specimen:
            return nil
        }
    }

    /// 표본은 bbox가 없어 크기를 모르므로 앞에 도감번호순으로 두고, 파생은 bbox 면적이 큰 것부터 둔다.
    private static func isLarger(_ a: Node, _ b: Node) -> Bool {
        let (areaA, areaB) = (area(a), area(b))
        return areaA == areaB ? a.dexNo < b.dexNo : areaA > areaB
    }

    private static func area(_ node: Node) -> Double {
        if case let .derived(_, bbox) = node.image { return bbox.area }
        return .infinity
    }
}

/// 정사각형에 가까운 격자. 열이 행보다 적지 않다.
public struct GridLayout: Equatable, Sendable {
    public let columns: Int
    public let rows: Int

    public init(count: Int) {
        guard count > 0 else {
            columns = 0
            rows = 0
            return
        }
        columns = Int(Double(count).squareRoot().rounded(.up))
        rows = (count + columns - 1) / columns
    }
}
