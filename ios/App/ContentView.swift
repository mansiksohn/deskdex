import SwiftUI
import SwiftData
import DeskDexKit

/// 앱 루트. 지금은 명명 스와이프 하나이고, 저장소가 비어 있으면 `SampleData`로 채운다.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: NamingSwipeViewModel?

    var body: some View {
        Group {
            if let viewModel {
                NamingSwipeView(viewModel: viewModel)
            } else {
                ProgressView()
            }
        }
        .task {
            guard viewModel == nil else { return }
            seedSampleDataIfEmpty()
            viewModel = makeViewModel()
        }
    }

    /// 세션 시작 시점의 스냅샷. 스와이프 중에 큐가 다시 섞이지 않게 `@Query`로 실시간 반영하지 않는다.
    private func makeViewModel() -> NamingSwipeViewModel {
        let descriptor = FetchDescriptor<PersistentNode>(
            predicate: #Predicate<PersistentNode> { record in
                record.statusRaw == "active" && record.labelStatusRaw != "confirmed"
            }
        )
        let records = (try? modelContext.fetch(descriptor)) ?? []
        return NamingSwipeViewModel(candidates: records.map { $0.toDomain() }, onCommit: commit)
    }

    private func commit(_ node: Node) {
        let targetID = node.id
        let descriptor = FetchDescriptor<PersistentNode>(
            predicate: #Predicate<PersistentNode> { $0.id == targetID }
        )
        if let record = try? modelContext.fetch(descriptor).first {
            record.update(from: node)
        } else {
            modelContext.insert(PersistentNode(node: node))
        }
        try? modelContext.save()
    }

    private func seedSampleDataIfEmpty() {
        let existing = (try? modelContext.fetchCount(FetchDescriptor<PersistentNode>())) ?? 0
        guard existing == 0 else { return }
        modelContext.insert(PersistentScene(scene: SampleData.scene))
        for node in SampleData.nodes {
            modelContext.insert(PersistentNode(node: node))
        }
        try? modelContext.save()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [PersistentNode.self, PersistentScene.self], inMemory: true)
}
