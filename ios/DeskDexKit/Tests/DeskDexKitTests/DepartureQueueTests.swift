import XCTest
@testable import DeskDexKit

final class DepartureQueueTests: XCTestCase {
    private func node(dexNo: Int = 1, missed: Int = 0, status: NodeStatus = .active) -> Node {
        Node(dexNo: dexNo, kind: .object, label: "머그", labelAI: "흰 컵", labelStatus: .confirmed,
             category: .drinkware, status: status, missedCount: missed,
             image: .specimen(fileID: UUID()), note: "선물")
    }

    // MARK: 선별과 순서

    func testThreshold_twoIsNotAsked_threeIs() {
        XCTAssertEqual(DepartureQueue.defaultMissedThreshold, 3)
        let nodes = [node(dexNo: 1, missed: 2), node(dexNo: 2, missed: 3)]
        XCTAssertEqual(DepartureQueue.candidates(in: nodes).map(\.dexNo), [2])
        XCTAssertEqual(DepartureQueue.candidates(in: nodes, threshold: 2).map(\.dexNo), [2, 1])
    }

    func testGoneNodes_areNotAsked() {
        XCTAssertTrue(DepartureQueue.candidates(in: [node(missed: 9, status: .gone)]).isEmpty)
    }

    func testGhostNodes_areNotAsked() throws {
        var ghost = try XCTUnwrap(Catalog(nodes: []).makeGhost(named: "우산"))
        ghost.missedCount = 9
        XCTAssertTrue(DepartureQueue.candidates(in: [ghost]).isEmpty)
    }

    func testOrder_mostMissedFirst_thenDexNo() {
        let nodes = [node(dexNo: 5, missed: 3), node(dexNo: 2, missed: 3), node(dexNo: 9, missed: 7)]
        XCTAssertEqual(DepartureQueue.candidates(in: nodes).map(\.dexNo), [9, 2, 5])
    }

    // MARK: 상태 전이

    func testConfirmedPresent_resetsOnlyMissedCount() {
        let before = node(missed: 4)
        var expected = before
        expected.missedCount = 0
        XCTAssertEqual(before.confirmedPresent(), expected)
        XCTAssertTrue(DepartureQueue.candidates(in: [before.confirmedPresent()]).isEmpty)
    }

    func testDeparted_setsStatusAndDate_keepsRecord() {
        let before = node(dexNo: 7, missed: 4)
        let date = Date(timeIntervalSince1970: 100)
        var expected = before
        expected.status = .gone
        expected.departedAt = date
        XCTAssertEqual(before.departed(at: date), expected)
        XCTAssertTrue(DepartureQueue.candidates(in: [before.departed(at: date)]).isEmpty)
    }

    func testDeparted_twice_keepsFirstDate() {
        let first = Date(timeIntervalSince1970: 100)
        let gone = node().departed(at: first).departed(at: Date(timeIntervalSince1970: 200))
        XCTAssertEqual(gone.departedAt, first)
    }

    func testReturned_isActiveAgainWithCleanCount() {
        let before = node(dexNo: 7, missed: 4)
        XCTAssertEqual(before.departed().returned(), before.confirmedPresent())
    }

    func testSampleData_hasNodesToAsk() {
        XCTAssertEqual(DepartureQueue.candidates(in: SampleData.nodes).map(\.dexNo), [5, 4])
    }
}
