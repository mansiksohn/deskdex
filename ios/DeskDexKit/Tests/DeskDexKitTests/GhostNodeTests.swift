import XCTest
@testable import DeskDexKit

final class GhostNodeTests: XCTestCase {
    private func node(dexNo: Int, label: String? = nil, status: NodeStatus = .active) -> Node {
        Node(dexNo: dexNo, kind: .object, label: label, labelAI: "물건", category: .unknown, status: status)
    }

    func testNextDexNo_neverReusesGoneNumbers() {
        XCTAssertEqual(Catalog(nodes: []).nextDexNo, 1)
        XCTAssertEqual(Catalog(nodes: [node(dexNo: 2), node(dexNo: 7, status: .gone)]).nextDexNo, 8)
    }

    func testMakeGhost_isConfirmedNameOnlyNode() throws {
        let ghost = try XCTUnwrap(Catalog(nodes: [node(dexNo: 3)]).makeGhost(named: "  검은   우산 "))
        XCTAssertEqual(ghost.dexNo, 4)
        XCTAssertEqual(ghost.label, "검은 우산")
        XCTAssertEqual(ghost.labelAI, "")
        XCTAssertEqual(ghost.labelStatus, .confirmed)
        XCTAssertEqual(ghost.status, .active)
        XCTAssertEqual(ghost.image, .none)
        XCTAssertFalse(ghost.needsInput)
        XCTAssertTrue(ghost.isGhost)
    }

    func testMakeGhost_blankName_isNil() {
        XCTAssertNil(Catalog(nodes: []).makeGhost(named: " \n "))
    }

    func testMakeGhost_sameActiveName_isNil() {
        let catalog = Catalog(nodes: [node(dexNo: 1, label: "검은 우산")])
        XCTAssertNil(catalog.makeGhost(named: "검은우산"))
    }

    func testMakeGhost_sameNameAsGoneNode_isAllowed() {
        let catalog = Catalog(nodes: [node(dexNo: 1, label: "우산", status: .gone)])
        XCTAssertEqual(catalog.makeGhost(named: "우산")?.dexNo, 2)
    }

    func testGhost_appearsInCatalogAndSearch_butNotInNamingQueue() throws {
        let ghost = try XCTUnwrap(Catalog(nodes: []).makeGhost(named: "우산"))
        let catalog = Catalog(nodes: [ghost])
        XCTAssertEqual(catalog.active, [ghost])
        XCTAssertTrue(catalog.namingCandidates.isEmpty)
        XCTAssertEqual(NodeSearch.results(for: "우산", in: catalog).active, [ghost])
    }

    func testIsGhost_falseForParsedOrPhotographedNodes() throws {
        XCTAssertFalse(node(dexNo: 1).isGhost, "장면에서 나온 미기록 카드는 AI 추정 이름이 있다")
        var photographed = try XCTUnwrap(Catalog(nodes: []).makeGhost(named: "우산"))
        photographed.image = .specimen(fileID: UUID())
        XCTAssertFalse(photographed.isGhost)
    }
}
