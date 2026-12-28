import Foundation

public struct MarkdownFile: Identifiable, Equatable, Sendable {
    public let name: String
    public let contents: String

    public var id: String { name }
}

/// 노드 하나를 `.md` 파일 하나로 옮긴다. 속성은 YAML 프론트매터, 본문은 `note` 그대로다(design.md "내보내기").
public enum MarkdownExport {
    /// 퇴장·유령 노드를 포함한 전부를 도감번호순으로. 파일 이름은 대소문자를 무시해도 겹치지 않는다.
    public static func files(for nodes: [Node]) -> [MarkdownFile] {
        var used: Set<String> = []
        return nodes.sorted { $0.dexNo < $1.dexNo }.map { node in
            var stem = fileStem(for: node)
            if used.contains(stem.lowercased()) {
                stem += "-\(node.id.uuidString)"
            }
            used.insert(stem.lowercased())
            return MarkdownFile(name: stem + ".md", contents: contents(of: node))
        }
    }

    // MARK: 파일 이름

    /// `001-이름`. 이름에 쓸 글자가 남지 않으면 번호만 쓴다.
    static func fileStem(for node: Node) -> String {
        let number = String(format: "%03d", node.dexNo)
        let name = safeName(node.displayName)
        return name.isEmpty ? number : "\(number)-\(name)"
    }

    /// 파일 이름 한도(255바이트)에 번호·확장자·중복 방지 꼬리가 들어갈 자리를 남긴다.
    private static let maxNameBytes = 180
    private static let unsafeScalars = CharacterSet(charactersIn: "/\\:*?\"<>|")
        .union(.controlCharacters)
        .union(.newlines)
    private static let edgeCharacters = CharacterSet(charactersIn: " .-")

    private static func safeName(_ text: String) -> String {
        let normalized = NodeSearch.normalized(text).precomposedStringWithCanonicalMapping
        var name = String(normalized.map { character in
            // 이모지를 잇는 ZWJ는 제어 문자로 분류되지만 파일 이름에 써도 된다.
            character.unicodeScalars.contains { $0 != "\u{200D}" && unsafeScalars.contains($0) } ? "-" : character
        })
        while name.utf8.count > maxNameBytes { name.removeLast() }
        return name.trimmingCharacters(in: edgeCharacters)
    }

    // MARK: 내용

    static func contents(of node: Node) -> String {
        let header = "---\n" + properties(of: node).map { "\($0): \($1)\n" }.joined() + "---\n"
        guard !node.note.isEmpty else { return header }
        return header + "\n" + node.note + (node.note.hasSuffix("\n") ? "" : "\n")
    }

    /// 키 이름은 design.md "노드"를 따른다. 값이 없는 속성은 적지 않는다.
    private static func properties(of node: Node) -> [(String, String)] {
        var result: [(String, String)] = [
            ("id", quoted(node.id.uuidString)),
            ("dex_no", "\(node.dexNo)"),
            ("kind", node.kind.rawValue),
        ]
        func add(_ key: String, _ value: String?) {
            if let value { result.append((key, value)) }
        }
        add("parent_id", node.parentID.map { quoted($0.uuidString) })
        add("label", node.label.map(quoted))
        add("label_ai", quoted(node.labelAI))
        add("label_status", node.labelStatus.rawValue)
        add("needs_input", "\(node.needsInput)")
        add("category", node.category.rawValue)
        add("zone", node.zone?.rawValue)
        add("support", node.support.rawValue)
        add("splittable", "\(node.splittable)")
        add("member_count", "\(node.memberCount)")
        add("activity", node.activity.map(quoted))
        add("status", node.status.rawValue)
        add("missed_count", "\(node.missedCount)")
        if node.isGhost { add("ghost", "true") }

        switch node.image {
        case .none:
            add("image", "none")
        case let .derived(sceneID, bbox):
            add("image", "derived")
            add("image_scene_id", quoted(sceneID.uuidString))
            add("image_bbox", list(bbox))
        case let .specimen(fileID):
            add("image", "specimen")
            add("image_file_id", quoted(fileID.uuidString))
        }
        add("scene_bbox", node.sceneBBox.map(list))
        add("crop_quality", node.cropQuality.map { "\($0)" })
        add("discovered_at", timestamp(node.discoveredAt))
        add("departed_at", node.departedAt.map(timestamp))
        return result
    }

    private static func list(_ bbox: BoundingBox) -> String {
        "[\(bbox.x0), \(bbox.y0), \(bbox.x1), \(bbox.y1)]"
    }

    private static func timestamp(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }

    /// 자유 문자열은 늘 큰따옴표로 감싼다. `yes`, `#`, `: ` 같은 값이 YAML 문법으로 읽히지 않는다.
    static func quoted(_ text: String) -> String {
        var escaped = ""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": escaped += "\\\""
            case "\\": escaped += "\\\\"
            case "\n": escaped += "\\n"
            case "\r": escaped += "\\r"
            case "\t": escaped += "\\t"
            case "\u{00}"..."\u{1F}", "\u{7F}"..."\u{9F}", "\u{2028}", "\u{2029}", "\u{FEFF}":
                escaped += String(format: "\\u%04X", scalar.value)
            default:
                escaped.unicodeScalars.append(scalar)
            }
        }
        return "\"\(escaped)\""
    }
}
