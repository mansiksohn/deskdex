import SwiftUI
import DeskDexKit

/// 카드 상세. 이름·카테고리·메모는 "저장"을 눌러야 반영되고, 퇴장과 복귀는 누르는 즉시 반영된다.
struct NodeDetailView: View {
    var node: Node
    var onUpdate: NodeUpdate

    @State private var name: String
    @State private var category: NodeCategory
    @State private var note: String
    @State private var isShowingError = false

    init(node: Node, onUpdate: @escaping NodeUpdate) {
        self.node = node
        self.onUpdate = onUpdate
        _name = State(initialValue: node.displayName)
        _category = State(initialValue: node.category)
        _note = State(initialValue: node.note)
    }

    private var isGone: Bool { node.status == .gone }

    private var hasChanges: Bool {
        name != node.displayName || category != node.category || note != node.note
    }

    var body: some View {
        Form {
            Section {
                CatalogArtworkView(image: node.image, category: node.category)
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .saturation(isGone ? 0 : 1)
                    .opacity(isGone ? 0.5 : 1)
                    .overlay(alignment: .topTrailing) {
                        if isGone { GoneLabel() }
                    }
                    .padding(.vertical, 8)
                    .accessibilityHidden(true)
            }

            Section("이름") {
                TextField("이름", text: $name)
                if !node.labelAI.isEmpty && node.labelAI != name {
                    LabeledContent("AI 추정", value: node.labelAI)
                }
                Picker("카테고리", selection: $category) {
                    ForEach(NodeCategory.allCases) { category in
                        Text(category.displayName).tag(category)
                    }
                }
            }

            Section {
                TextEditor(text: $note)
                    .frame(minHeight: 120)
                    .accessibilityLabel("메모")
            } header: {
                Text("메모")
            } footer: {
                if node.isGhost {
                    Text("찾으면 어디 있었는지 여기에 적어 주세요.")
                }
            }

            Section("기록") {
                LabeledContent("카드 상태", value: node.stateName)
                if node.kind == .cluster {
                    LabeledContent("군집", value: "\(node.memberCount)개")
                }
                LabeledContent("영역", value: node.zone?.displayName ?? "모름")
                LabeledContent("발견일") { Text(node.discoveredAt, style: .date) }
                if let departedAt = node.departedAt {
                    LabeledContent("퇴장일") { Text(departedAt, style: .date) }
                }
            }

            Section {
                if isGone {
                    Button("다시 돌아왔어요", systemImage: "arrow.uturn.backward") {
                        update { $0.returned() }
                    }
                } else {
                    Button("퇴장했어요", systemImage: "archivebox") {
                        update { $0.departed() }
                    }
                }
            } footer: {
                Text(isGone ? "도감으로 되돌린다. 번호와 기록은 그대로다." : "퇴장해도 번호와 기록은 남고, 언제든 되돌릴 수 있다.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("#\(node.dexNo)")
        .navigationBarTitleDisplayMode(.inline)
        // 고치던 내용이 뒤로 가기로 조용히 사라지지 않게 저장이나 취소를 고르게 한다.
        .navigationBarBackButtonHidden(hasChanges)
        .toolbar {
            if hasChanges {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소", action: resetDraft)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장", action: save)
                        .disabled(NodeSearch.normalized(name).isEmpty)
                }
            }
        }
        .saveErrorAlert(isPresented: $isShowingError)
    }

    private func save() {
        let edited = node.edited(name: name, category: category, note: note)
        if update({ $0.edited(name: name, category: category, note: note) }) {
            name = edited.displayName
        }
    }

    private func resetDraft() {
        name = node.displayName
        category = node.category
        note = node.note
    }

    @discardableResult
    private func update(_ change: (Node) -> Node) -> Bool {
        do {
            try onUpdate(node.id, change)
            return true
        } catch {
            isShowingError = true
            return false
        }
    }
}

private extension NodeZone {
    var displayName: String {
        switch self {
        case .hot: return "바로 손 닿는 곳"
        case .warm: return "팔을 뻗으면 닿는 곳"
        case .cold: return "손이 잘 안 닿는 곳"
        }
    }
}

#Preview("활성") {
    NavigationStack {
        NodeDetailView(node: SampleData.nodes[6]) { _, _ in }
    }
}

#Preview("퇴장") {
    NavigationStack {
        NodeDetailView(node: SampleData.nodes[9]) { _, _ in }
    }
}
