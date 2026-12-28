import Foundation

/// 도감 정렬. 기본은 도감번호순이다(design.md "도감 (홈)").
public enum CatalogOrder: String, CaseIterable, Identifiable, Equatable, Hashable, Sendable {
    case dexNo
    case cluster

    public var id: String { rawValue }
}

/// 도감의 한 구획. `cluster`가 nil이면 특정 군집에 속하지 않는 카드들이다.
public struct CatalogSection: Identifiable, Equatable, Sendable {
    public var cluster: Node?

    /// 군집 구획이면 군집 카드가 맨 앞이고 소속 물건이 뒤따른다.
    public var nodes: [Node]

    public var id: String { cluster?.id.uuidString ?? "unclustered" }
}

/// `n/N 표본 확보`. 분모는 활성 카드 전부라 물건이 늘면 함께 커진다(design.md "진행률 분모").
public struct SpecimenProgress: Equatable, Sendable {
    public var collected: Int
    public var total: Int

    /// 카드가 하나도 없으면 0.
    public var fraction: Double {
        total == 0 ? 0 : Double(collected) / Double(total)
    }
}

/// 도감 화면이 보여 줄 목록의 순수 로직. 퇴장 여부는 `status`를 읽기만 하고 판정하지 않는다.
public struct Catalog: Equatable, Sendable {
    /// 둘 다 도감번호순.
    public let active: [Node]
    public let gone: [Node]

    public init(nodes: [Node]) {
        let sorted = nodes.sorted { $0.dexNo < $1.dexNo }
        active = sorted.filter { $0.status == .active }
        gone = sorted.filter { $0.status == .gone }
    }

    public var progress: SpecimenProgress {
        SpecimenProgress(collected: active.filter(\.image.isSpecimen).count, total: active.count)
    }

    /// 명명 스와이프에 넘길 카드. 큐 안의 순서는 `NamingQueue`가 정한다.
    public var namingCandidates: [Node] {
        active.filter { $0.labelStatus != .confirmed }
    }

    /// 활성 카드의 배열. 카드가 없는 구획은 만들지 않는다.
    public func sections(by order: CatalogOrder) -> [CatalogSection] {
        switch order {
        case .dexNo:
            return active.isEmpty ? [] : [CatalogSection(cluster: nil, nodes: active)]
        case .cluster:
            return clusterSections()
        }
    }

    /// 군집은 군집 카드의 번호순, 군집에 속하지 않는 물건은 맨 뒤.
    /// 소속 군집이 활성 목록에 없으면(퇴장 등) 무소속으로 보여 카드가 사라지지 않게 한다.
    private func clusterSections() -> [CatalogSection] {
        let clusters = active.filter { $0.kind == .cluster }
        let clusterIDs = Set(clusters.map(\.id))
        var members: [UUID: [Node]] = [:]
        var unclustered: [Node] = []

        for node in active where node.kind != .cluster {
            if let parentID = node.parentID, clusterIDs.contains(parentID) {
                members[parentID, default: []].append(node)
            } else {
                unclustered.append(node)
            }
        }

        var sections = clusters.map { cluster in
            CatalogSection(cluster: cluster, nodes: [cluster] + (members[cluster.id] ?? []))
        }
        if !unclustered.isEmpty {
            sections.append(CatalogSection(cluster: nil, nodes: unclustered))
        }
        return sections
    }
}

extension Node {
    /// 화면에 보일 이름. 확정 전에는 AI 추정 이름을 쓴다.
    public var displayName: String { label ?? labelAI }
}

extension NodeImage {
    public var isSpecimen: Bool {
        if case .specimen = self { return true }
        return false
    }
}
