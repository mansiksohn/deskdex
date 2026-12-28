import SwiftUI
import SwiftData
import DeskDexKit

/// 앱 루트. 도감(홈)을 띄우고 명명 스와이프를 그 위에 연다. 저장소가 비어 있으면 `SampleData`로 채운다.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PersistentNode.dexNo) private var records: [PersistentNode]
    @State private var isReady = false
    @State private var namingSession: NamingSwipeViewModel?

    var body: some View {
        let catalog = Catalog(nodes: records.map { $0.toDomain() })
        Group {
            if isReady {
                CatalogView(
                    catalog: catalog,
                    onStartNaming: { startNaming(catalog.namingCandidates) },
                    onAddGhost: addGhost,
                    onUpdate: update
                )
            } else {
                ProgressView()
            }
        }
        .task {
            guard !isReady else { return }
            seedSampleDataIfEmpty()
            isReady = true
        }
        .fullScreenCover(item: $namingSession) { session in
            NamingSwipeView(viewModel: session) { namingSession = nil }
        }
    }

    /// 여는 시점의 스냅샷을 넘긴다. 스와이프 중에 큐가 `@Query` 갱신으로 다시 섞이지 않는다.
    private func startNaming(_ candidates: [Node]) {
        namingSession = NamingSwipeViewModel(candidates: candidates, onCommit: commit)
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

    private struct MissingRecord: Error {}

    private func update(_ id: UUID, _ change: (Node) -> Node) throws {
        let descriptor = FetchDescriptor<PersistentNode>(
            predicate: #Predicate<PersistentNode> { $0.id == id }
        )
        guard let record = try modelContext.fetch(descriptor).first else { throw MissingRecord() }
        record.update(from: change(record.toDomain()))
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    /// 연달아 눌러도 번호나 이름이 겹치지 않게 저장소를 새로 읽어 만든다.
    private func addGhost(named query: String) throws -> Node? {
        let stored = try modelContext.fetch(FetchDescriptor<PersistentNode>())
        guard let ghost = Catalog(nodes: stored.map { $0.toDomain() }).makeGhost(named: query) else { return nil }
        modelContext.insert(PersistentNode(node: ghost))
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
        return ghost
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
