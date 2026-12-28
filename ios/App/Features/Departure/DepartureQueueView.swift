import SwiftUI
import DeskDexKit

/// "아직 있나요?" 확인 시트. 고른 카드는 저장되는 대로 목록에서 빠진다.
struct DepartureQueueView: View {
    var nodes: [Node]
    var onUpdate: NodeUpdate

    @Environment(\.dismiss) private var dismiss
    @State private var isShowingError = false

    var body: some View {
        NavigationStack {
            Group {
                if nodes.isEmpty {
                    ContentUnavailableView {
                        Label("모두 확인했다", systemImage: "checkmark.seal")
                    } actions: {
                        Button("도감으로") { dismiss() }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    queue
                }
            }
            .navigationTitle("아직 있나요?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .saveErrorAlert(isPresented: $isShowingError)
    }

    private var queue: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("최근 사진에서 계속 안 보인 물건이다. 퇴장해도 번호와 기록은 남고, 퇴장 탭에서 되돌릴 수 있다.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(nodes) { node in
                    card(node)
                }
            }
            .padding(16)
            .animation(.default, value: nodes.map(\.id))
        }
    }

    private func card(_ node: Node) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CatalogArtworkView(image: node.image, category: node.category)
                    .frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(node.displayName)
                        .font(.body.weight(.medium))
                    Text("#\(node.dexNo) · 사진 \(node.missedCount)번 연속 안 보임")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)

            HStack(spacing: 12) {
                Button {
                    update(node) { $0.departed() }
                } label: {
                    Text("퇴장했어요").frame(maxWidth: .infinity)
                }
                Button {
                    update(node) { $0.confirmedPresent() }
                } label: {
                    Text("아직 있어요").frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.bordered)
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        }
    }

    private func update(_ node: Node, _ change: (Node) -> Node) {
        do {
            try onUpdate(node.id, change)
        } catch {
            isShowingError = true
        }
    }
}

#Preview {
    DepartureQueueView(nodes: DepartureQueue.candidates(in: SampleData.nodes)) { _, _ in }
}
