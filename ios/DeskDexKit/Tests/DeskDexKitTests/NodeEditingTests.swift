import XCTest
@testable import DeskDexKit

final class NodeEditingTests: XCTestCase {
    private let pending = Node(dexNo: 1, kind: .object, labelAI: "흰 컵", category: .unknown, needsInput: true)

    func testRename_confirmsNameAndKeepsAILabel() {
        let edited = pending.edited(name: "  고양이   머그 ", category: .drinkware, note: "")
        XCTAssertEqual(edited.label, "고양이 머그")
        XCTAssertEqual(edited.labelAI, "흰 컵")
        XCTAssertEqual(edited.labelStatus, .confirmed)
        XCTAssertEqual(edited.category, .drinkware)
        XCTAssertFalse(edited.needsInput)
    }

    func testNoteOnly_doesNotConfirmAILabel() {
        let edited = pending.edited(name: "흰 컵", category: .unknown, note: "창가\n두 번째 줄 ")
        var expected = pending
        expected.note = "창가\n두 번째 줄 "
        XCTAssertEqual(edited, expected)
    }

    func testBlankName_keepsCurrentName() {
        let named = pending.edited(name: "머그", category: .unknown, note: "")
        XCTAssertEqual(named.edited(name: " \n ", category: .unknown, note: "").label, "머그")
    }
}
