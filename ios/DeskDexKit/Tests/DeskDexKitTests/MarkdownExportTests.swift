import XCTest
@testable import DeskDexKit

final class MarkdownExportTests: XCTestCase {
    private func node(
        dexNo: Int = 1, label: String? = "머그", status: NodeStatus = .active,
        image: NodeImage = .none, note: String = "", departedAt: Date? = nil
    ) -> Node {
        Node(dexNo: dexNo, kind: .object, label: label, labelAI: "흰 컵", category: .drinkware, status: status,
             image: image, note: note, discoveredAt: Date(timeIntervalSince1970: 0), departedAt: departedAt)
    }

    // MARK: 파일 이름

    func testFileName_padsNumberAndUsesDisplayName() {
        XCTAssertEqual(MarkdownExport.files(for: [node(dexNo: 7)]).map(\.name), ["007-머그.md"])
        XCTAssertEqual(MarkdownExport.fileStem(for: node(dexNo: 1234, label: nil)), "1234-흰 컵")
    }

    func testFileName_replacesUnsafeCharacters() {
        XCTAssertEqual(MarkdownExport.fileStem(for: node(label: "USB/C: 허브?")), "001-USB-C- 허브")
        XCTAssertEqual(MarkdownExport.fileStem(for: node(label: "../../비밀")), "001-비밀")
        XCTAssertEqual(MarkdownExport.fileStem(for: node(label: "두\n줄")), "001-두 줄")
        XCTAssertEqual(MarkdownExport.fileStem(for: node(label: "///")), "001")
        XCTAssertEqual(MarkdownExport.fileStem(for: node(label: "👩‍💻 스티커")), "001-👩‍💻 스티커")
    }

    func testFileName_staysWithinFileSystemLimit() {
        let name = MarkdownExport.files(for: [node(label: String(repeating: "가", count: 500))])[0].name
        XCTAssertLessThanOrEqual(name.utf8.count, 255)
        XCTAssertTrue(name.hasSuffix("가.md"))
    }

    func testFileNames_neverCollide() {
        let files = MarkdownExport.files(for: [node(label: "Cup"), node(label: "cup"), node(label: "CUP")])
        XCTAssertEqual(Set(files.map { $0.name.lowercased() }).count, 3)
    }

    // MARK: 프론트매터

    func testContents_fullFrontmatterAndBody() {
        let id = UUID(), sceneID = UUID()
        let item = Node(
            id: id, dexNo: 3, kind: .cluster, label: "펜꽂이", labelAI: "검은 펜꽂이", labelStatus: .confirmed,
            category: .writing, zone: .hot, support: .desk, memberCount: 12, activity: "필기",
            image: .derived(sceneID: sceneID, bbox: BoundingBox(x0: 0.1, y0: 0.2, x1: 0.3, y1: 0.4)),
            cropQuality: 0.8, note: "선물\n\n- 2019년", discoveredAt: Date(timeIntervalSince1970: 0)
        )
        XCTAssertEqual(MarkdownExport.contents(of: item), """
        ---
        id: "\(id.uuidString)"
        dex_no: 3
        kind: cluster
        label: "펜꽂이"
        label_ai: "검은 펜꽂이"
        label_status: confirmed
        needs_input: false
        category: writing
        zone: hot
        support: desk
        splittable: true
        member_count: 12
        activity: "필기"
        status: active
        missed_count: 0
        image: derived
        image_scene_id: "\(sceneID.uuidString)"
        image_bbox: [0.1, 0.2, 0.3, 0.4]
        crop_quality: 0.8
        discovered_at: 1970-01-01T00:00:00Z
        ---

        선물

        - 2019년

        """)
    }

    func testSpecimen_writesSceneBBox() {
        var specimen = node(image: .specimen(fileID: UUID()))
        XCTAssertFalse(MarkdownExport.contents(of: specimen).contains("scene_bbox"))
        specimen.sceneBBox = BoundingBox(x0: 0.1, y0: 0.2, x1: 0.3, y1: 0.4)
        XCTAssertTrue(MarkdownExport.contents(of: specimen).contains("\nscene_bbox: [0.1, 0.2, 0.3, 0.4]\n"))
    }

    func testEmptyNote_endsAfterFrontmatter() {
        XCTAssertTrue(MarkdownExport.contents(of: node()).hasSuffix("\n---\n"))
    }

    func testQuoted_escapesYAMLSpecials() {
        XCTAssertEqual(MarkdownExport.quoted(#"3" 자: \ #1"#), #""3\" 자: \\ #1""#)
        XCTAssertEqual(MarkdownExport.quoted("a\nb\r\n\tc\u{0}"), #""a\nb\r\n\tc\u0000""#)
        XCTAssertEqual(MarkdownExport.quoted("yes"), #""yes""#)
    }

    // MARK: 퇴장·유령

    func testGoneNode_isExportedWithDepartedAt() {
        let gone = node(status: .gone, departedAt: Date(timeIntervalSince1970: 86_400))
        let contents = MarkdownExport.files(for: [gone])[0].contents
        XCTAssertTrue(contents.contains("status: gone\n"))
        XCTAssertTrue(contents.contains("departed_at: 1970-01-02T00:00:00Z\n"))
    }

    func testGhostNode_isMarked() throws {
        let ghost = try XCTUnwrap(Catalog(nodes: []).makeGhost(named: "우산"))
        let contents = MarkdownExport.contents(of: ghost)
        XCTAssertTrue(contents.contains("label_ai: \"\"\n"))
        XCTAssertTrue(contents.contains("ghost: true\n"))
        XCTAssertFalse(MarkdownExport.contents(of: node()).contains("ghost:"))
    }

    func testSampleData_exportsOneFilePerNode() {
        let files = MarkdownExport.files(for: SampleData.nodes)
        XCTAssertEqual(files.count, SampleData.nodes.count)
        XCTAssertEqual(Set(files.map(\.name)).count, files.count)
    }
}
