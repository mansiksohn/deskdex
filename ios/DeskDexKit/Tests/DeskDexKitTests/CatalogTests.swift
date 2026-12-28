import XCTest
@testable import DeskDexKit

final class CatalogTests: XCTestCase {
    private func node(
        dexNo: Int,
        kind: NodeKind = .object,
        parentID: UUID? = nil,
        labelStatus: LabelStatus = .pending,
        status: NodeStatus = .active,
        missedCount: Int = 0,
        image: NodeImage = .none
    ) -> Node {
        Node(dexNo: dexNo, kind: kind, parentID: parentID, labelAI: "물건", labelStatus: labelStatus,
             category: .unknown, status: status, missedCount: missedCount, image: image)
    }

    private func dexNos(_ sections: [CatalogSection]) -> [[Int]] {
        sections.map { $0.nodes.map(\.dexNo) }
    }

    // MARK: 활성 / 퇴장

    func testSplitsActiveAndGone_eachSortedByDexNo() {
        let catalog = Catalog(nodes: [
            node(dexNo: 4, status: .gone), node(dexNo: 3), node(dexNo: 1), node(dexNo: 2, status: .gone),
        ])
        XCTAssertEqual(catalog.active.map(\.dexNo), [1, 3])
        XCTAssertEqual(catalog.gone.map(\.dexNo), [2, 4])
    }

    func testMissedCountAlone_doesNotMoveNodeToGone() {
        let catalog = Catalog(nodes: [node(dexNo: 1, missedCount: 10)])
        XCTAssertEqual(catalog.active.count, 1, "퇴장은 사용자가 누를 때만 붙는다")
        XCTAssertTrue(catalog.gone.isEmpty)
    }

    // MARK: 진행률

    func testProgress_countsOnlySpecimensAmongActive() {
        let derived = NodeImage.derived(sceneID: UUID(), bbox: BoundingBox(x0: 0, y0: 0, x1: 0.1, y1: 0.1))
        let catalog = Catalog(nodes: [
            node(dexNo: 1, image: .specimen(fileID: UUID())),
            node(dexNo: 2, image: derived),
            node(dexNo: 3),
            node(dexNo: 4),
            node(dexNo: 5, status: .gone, image: .specimen(fileID: UUID())),
        ])
        XCTAssertEqual(catalog.progress, SpecimenProgress(collected: 1, total: 4))
        XCTAssertEqual(catalog.progress.fraction, 0.25)
    }

    func testProgress_emptyCatalog_isZero() {
        XCTAssertEqual(Catalog(nodes: []).progress.fraction, 0)
    }

    // MARK: 정렬

    func testDexNoOrder_isSingleSection() {
        let cluster = node(dexNo: 2, kind: .cluster)
        let catalog = Catalog(nodes: [node(dexNo: 3, parentID: cluster.id), cluster, node(dexNo: 1)])
        XCTAssertEqual(dexNos(catalog.sections(by: .dexNo)), [[1, 2, 3]])
    }

    func testClusterOrder_clusterFirstThenMembers_unclusteredLast() {
        let pens = node(dexNo: 5, kind: .cluster)
        let coffee = node(dexNo: 2, kind: .cluster)
        let catalog = Catalog(nodes: [
            node(dexNo: 1),
            node(dexNo: 7, parentID: pens.id), node(dexNo: 3, parentID: pens.id),
            node(dexNo: 6, parentID: coffee.id),
            pens, coffee,
        ])
        let sections = catalog.sections(by: .cluster)
        XCTAssertEqual(dexNos(sections), [[2, 6], [5, 3, 7], [1]])
        XCTAssertEqual(sections.map { $0.cluster?.dexNo }, [2, 5, nil])
    }

    func testClusterOrder_memberOfGoneOrMissingCluster_isUnclustered() {
        let gone = node(dexNo: 1, kind: .cluster, status: .gone)
        let catalog = Catalog(nodes: [
            gone, node(dexNo: 2, parentID: gone.id), node(dexNo: 3, parentID: UUID()),
        ])
        XCTAssertEqual(dexNos(catalog.sections(by: .cluster)), [[2, 3]])
    }

    func testSections_emptyCatalog_hasNoSections() {
        for order in CatalogOrder.allCases {
            XCTAssertTrue(Catalog(nodes: []).sections(by: order).isEmpty)
        }
    }

    // MARK: 명명 연결

    func testNamingCandidates_activePendingAndDeferredOnly() {
        let catalog = Catalog(nodes: [
            node(dexNo: 1, labelStatus: .pending),
            node(dexNo: 2, labelStatus: .deferred),
            node(dexNo: 3, labelStatus: .confirmed),
            node(dexNo: 4, labelStatus: .pending, status: .gone),
        ])
        XCTAssertEqual(catalog.namingCandidates.map(\.dexNo), [1, 2])
    }

    func testDisplayName_prefersConfirmedLabel() {
        var item = node(dexNo: 1)
        XCTAssertEqual(item.displayName, "물건")
        item.label = "머그"
        XCTAssertEqual(item.displayName, "머그")
    }

    // MARK: 샘플 데이터 — 도감의 모든 상태를 눈으로 볼 수 있어야 한다

    func testSampleData_coversEveryCatalogState() {
        let catalog = Catalog(nodes: SampleData.nodes)
        XCTAssertEqual(Set(SampleData.nodes.map(\.dexNo)).count, SampleData.nodes.count, "도감번호는 겹치지 않는다")
        XCTAssertTrue(catalog.active.contains { $0.image == .none })
        XCTAssertTrue(catalog.active.contains { $0.image.isSpecimen })
        XCTAssertTrue(catalog.active.contains { $0.image != .none && !$0.image.isSpecimen })
        XCTAssertTrue(catalog.sections(by: .cluster).contains { $0.cluster != nil && $0.nodes.count > 1 })
        XCTAssertFalse(catalog.namingCandidates.isEmpty)
        XCTAssertFalse(catalog.gone.isEmpty)
        XCTAssertTrue(catalog.gone.allSatisfy { $0.departedAt != nil })
    }
}
