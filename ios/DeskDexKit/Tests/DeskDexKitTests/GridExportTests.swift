import XCTest
@testable import DeskDexKit

final class GridExportTests: XCTestCase {
    private func derived(
        _ dexNo: Int, side: Double = 0.1, cropQuality: Double? = 0.9, status: NodeStatus = .active
    ) -> Node {
        Node(dexNo: dexNo, kind: .object, labelAI: "물건", category: .unknown, status: status,
             image: .derived(sceneID: UUID(), bbox: BoundingBox(x0: 0, y0: 0, x1: side, y1: side)),
             cropQuality: cropQuality)
    }

    private func node(_ dexNo: Int, image: NodeImage, status: NodeStatus = .active, cropQuality: Double? = nil) -> Node {
        Node(dexNo: dexNo, kind: .object, labelAI: "물건", category: .unknown, status: status,
             image: image, cropQuality: cropQuality)
    }

    // MARK: 필터

    func testExcludesGoneNoImageAndLowQuality_withReasons() throws {
        let ghost = try XCTUnwrap(Catalog(nodes: [derived(4)]).makeGhost(named: "우산"))
        let export = GridExport(nodes: [
            derived(1), derived(2, status: .gone), node(3, image: .none), derived(4, cropQuality: 0.59), ghost,
        ])
        XCTAssertEqual(export.nodes.map(\.dexNo), [1])
        XCTAssertEqual(export.excluded.map(\.node.dexNo), [2, 3, 4, 5])
        XCTAssertEqual(export.excluded.map(\.reason), [.gone, .noImage, .lowCropQuality, .noImage])
        XCTAssertEqual(export.excludedCount(.noImage), 2)
    }

    func testCropQualityBoundary_isInclusive() {
        XCTAssertEqual(GridExport(nodes: [derived(1, cropQuality: 0.60)]).nodes.count, 1)
    }

    func testUnknownCropQuality_isIncluded() {
        XCTAssertEqual(GridExport(nodes: [derived(1, cropQuality: nil)]).nodes.count, 1)
    }

    func testSpecimen_ignoresSceneCropQuality() {
        let specimen = node(1, image: .specimen(fileID: UUID()), cropQuality: 0.1)
        XCTAssertEqual(GridExport(nodes: [specimen]).nodes.count, 1)
    }

    // MARK: 정렬

    func testSortsByAreaDescending_tieBrokenByDexNo() {
        let export = GridExport(nodes: [
            derived(4, side: 0.2), derived(1, side: 0.1), derived(3, side: 0.3), derived(2, side: 0.2),
        ])
        XCTAssertEqual(export.nodes.map(\.dexNo), [3, 2, 4, 1])
    }

    func testSpecimen_keepsPlaceBySceneBBox() {
        let specimen = derived(2, side: 0.2).captured(specimen: UUID())
        let export = GridExport(nodes: [derived(1, side: 0.1), specimen, derived(3, side: 0.3)])
        XCTAssertEqual(export.nodes.map(\.dexNo), [3, 2, 1])
    }

    func testSpecimenWithoutSceneBBox_goesLast_byDexNo() {
        let export = GridExport(nodes: [
            node(5, image: .specimen(fileID: UUID())), node(2, image: .specimen(fileID: UUID())), derived(9, side: 0.01),
        ])
        XCTAssertEqual(export.nodes.map(\.dexNo), [9, 2, 5])
    }

    func testCaptured_keepsFirstSceneBBoxOnRetake() {
        let original = derived(1, side: 0.2)
        let retake = UUID()
        let node = original.captured(specimen: UUID()).captured(specimen: retake)
        XCTAssertEqual(node.image, .specimen(fileID: retake))
        XCTAssertEqual(node.sceneBBox, original.sizeBBox)
        XCTAssertNil(self.node(2, image: .none).captured(specimen: UUID()).sceneBBox)
    }

    // MARK: 격자

    func testLayout_isNearSquareAndFitsEverything() {
        let expected = [0: (0, 0), 1: (1, 1), 2: (2, 1), 3: (2, 2), 5: (3, 2), 9: (3, 3), 10: (4, 3), 17: (5, 4)]
        for (count, size) in expected {
            let layout = GridLayout(count: count)
            XCTAssertEqual(layout.columns, size.0, "\(count)장의 열")
            XCTAssertEqual(layout.rows, size.1, "\(count)장의 행")
        }
    }

    func testRows_keepOrderAndLeaveLastRowShort() {
        let export = GridExport(nodes: (1...5).map { derived($0) })
        XCTAssertEqual(export.rows.map { $0.map(\.dexNo) }, [[1, 2, 3], [4, 5]])
        XCTAssertEqual(export.rows.count, export.layout.rows)
    }

    func testEmpty_hasNoRows() {
        XCTAssertTrue(GridExport(nodes: []).rows.isEmpty)
    }

    func testSampleData_showsEveryExclusionReason() {
        let export = GridExport(nodes: SampleData.nodes)
        XCTAssertEqual(export.nodes.map(\.dexNo), [5, 3, 2, 7, 4, 8])
        for reason in GridExport.ExclusionReason.allCases {
            XCTAssertGreaterThan(export.excludedCount(reason), 0, "\(reason)")
        }
    }
}
