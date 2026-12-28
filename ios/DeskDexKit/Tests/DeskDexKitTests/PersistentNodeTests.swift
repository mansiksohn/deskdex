#if canImport(SwiftData)
import XCTest
@testable import DeskDexKit

/// 컬럼을 손으로 펼치므로 빠진 필드가 없는지 왕복시켜 본다.
final class PersistentNodeTests: XCTestCase {
    func testRoundTrip_keepsEveryField() {
        for node in SampleData.nodes {
            XCTAssertEqual(PersistentNode(node: node).toDomain(), node)
        }
    }

    func testUpdate_overwritesEveryField() {
        let record = PersistentNode(node: SampleData.nodes[0])
        for var node in SampleData.nodes {
            node.id = record.id
            record.update(from: node)
            XCTAssertEqual(record.toDomain(), node)
        }
    }
}
#endif
