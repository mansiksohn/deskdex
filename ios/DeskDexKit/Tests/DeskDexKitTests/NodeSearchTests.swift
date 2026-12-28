import XCTest
@testable import DeskDexKit

final class NodeSearchTests: XCTestCase {
    private func node(
        dexNo: Int,
        label: String? = nil,
        labelAI: String = "물건",
        category: NodeCategory = .unknown,
        activity: String? = nil,
        status: NodeStatus = .active,
        note: String = ""
    ) -> Node {
        Node(dexNo: dexNo, kind: .object, label: label, labelAI: labelAI, category: category,
             activity: activity, status: status, note: note)
    }

    private func activeHits(_ query: String, _ nodes: [Node]) -> [Int] {
        NodeSearch.results(for: query, in: Catalog(nodes: nodes)).active.map(\.dexNo)
    }

    // MARK: 매칭 대상

    func testMatchesEveryField() {
        let nodes = [
            node(dexNo: 1, label: "고양이 머그"),
            node(dexNo: 2, labelAI: "검은 키보드"),
            node(dexNo: 3, category: .lighting),
            node(dexNo: 4, activity: "커피"),
            node(dexNo: 5, note: "도쿄에서 샀다"),
        ]
        XCTAssertEqual(activeHits("머그", nodes), [1])
        XCTAssertEqual(activeHits("키보드", nodes), [2])
        XCTAssertEqual(activeHits("조명", nodes), [3])
        XCTAssertEqual(activeHits("커피", nodes), [4])
        XCTAssertEqual(activeHits("도쿄", nodes), [5])
        XCTAssertEqual(activeHits("우산", nodes), [])
    }

    func testAILabel_stillMatchesAfterRename() {
        XCTAssertEqual(activeHits("흰색", [node(dexNo: 1, label: "고양이 머그", labelAI: "흰색 머그컵")]), [1])
    }

    // MARK: 검색어 정리

    func testIgnoresCaseAndSpacing() {
        let nodes = [node(dexNo: 1, label: "SF 명예의 전당")]
        XCTAssertEqual(activeHits("  sf  ", nodes), [1])
        XCTAssertEqual(activeHits("명예의전당", nodes), [1])
        XCTAssertEqual(activeHits("전당   sf", nodes), [1], "낱말 순서는 상관없다")
    }

    func testAllTermsMustMatch() {
        let nodes = [node(dexNo: 1, label: "파란 펜"), node(dexNo: 2, label: "검은 펜")]
        XCTAssertEqual(activeHits("파란 펜", nodes), [1])
    }

    func testBlankQuery_findsNothing() {
        XCTAssertEqual(activeHits("", [node(dexNo: 1)]), [])
        XCTAssertEqual(activeHits(" \n\t ", [node(dexNo: 1)]), [])
    }

    func testNormalized_trimsAndCollapsesWhitespace() {
        XCTAssertEqual(NodeSearch.normalized("  검은 \n  우산 "), "검은 우산")
    }

    // MARK: 순서와 활성/퇴장 구분

    func testNameHitsComeBeforeOtherFields() {
        let nodes = [node(dexNo: 1, note: "펜 옆"), node(dexNo: 3, label: "펜"), node(dexNo: 2, label: "펜꽂이")]
        XCTAssertEqual(activeHits("펜", nodes), [2, 3, 1])
    }

    func testGoneNodesAreFoundSeparately() {
        let results = NodeSearch.results(for: "마우스", in: Catalog(nodes: [
            node(dexNo: 1, label: "유선 마우스", status: .gone), node(dexNo: 2, label: "무선 마우스"),
        ]))
        XCTAssertEqual(results.active.map(\.dexNo), [2])
        XCTAssertEqual(results.gone.map(\.dexNo), [1])
        XCTAssertFalse(results.isEmpty)
    }
}
