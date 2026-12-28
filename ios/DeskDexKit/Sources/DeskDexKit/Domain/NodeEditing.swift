import Foundation

extension Node {
    /// 상세 화면의 수정을 반영한다. 이름을 바꾸면 명명 스와이프의 "맞음"처럼 확정된다.
    /// 이름이 비었거나 그대로면 명명 상태를 건드리지 않는다(메모만 고쳤다고 AI 추정 이름이 확정되지 않게).
    public func edited(name: String, category: NodeCategory, note: String) -> Node {
        var node = self
        let newName = NodeSearch.normalized(name)
        if !newName.isEmpty && newName != NodeSearch.normalized(displayName) {
            node.label = newName
            node.labelStatus = .confirmed
            node.needsInput = false
        }
        node.category = category
        node.note = note
        return node
    }
}
