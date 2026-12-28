import SwiftUI
import DeskDexKit

/// 검색 결과. 하나도 없으면 유령 노드로 등록하도록 권한다(design.md "검색").
struct SearchResultsView: View {
    var catalog: Catalog
    var query: String
    /// 이미 있는 이름이라 새로 만들지 않았으면 nil, 저장에 실패하면 던진다.
    var onAddGhost: (String) throws -> Node?

    @State private var addedGhost: Node?
    @State private var isShowingError = false

    var body: some View {
        let results = NodeSearch.results(for: query, in: catalog)
        VStack(alignment: .leading, spacing: 20) {
            if let addedGhost {
                addedBanner(addedGhost)
            }
            if results.isEmpty {
                ghostSuggestion
            } else {
                section("도감", results.active)
                section("퇴장", results.gone)
            }
        }
        .onChange(of: query) { addedGhost = nil }
        .saveErrorAlert(isPresented: $isShowingError)
    }

    @ViewBuilder
    private func section(_ title: String, _ nodes: [Node]) -> some View {
        if !nodes.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("\(title) \(nodes.count)")
                    .font(.headline)
                ForEach(nodes) { node in
                    NavigationLink(value: node.id) {
                        SearchResultRow(node: node)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var ghostSuggestion: some View {
        let name = NodeSearch.normalized(query)
        return VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("‘\(name)’ 검색 결과가 없다")
                .font(.headline)
            Text("이름만 먼저 도감에 올려 둘 수 있어요.\n찾으면 어디 있었는지 알려주세요")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                addGhost()
            } label: {
                Label("‘\(name)’ 도감에 올리기", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func addedBanner(_ ghost: Node) -> some View {
        Label {
            Text("#\(ghost.dexNo) \(ghost.displayName) 카드를 도감에 올렸다. 찾으면 어디 있었는지 알려주세요")
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
        .font(.subheadline)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.green.opacity(0.12))
        }
    }

    private func addGhost() {
        do {
            if let ghost = try onAddGhost(query) {
                addedGhost = ghost
            }
        } catch {
            isShowingError = true
        }
    }
}

private struct SearchResultRow: View {
    var node: Node

    private var isGone: Bool { node.status == .gone }

    var body: some View {
        HStack(spacing: 12) {
            CatalogArtworkView(image: node.image, category: node.category)
                .frame(width: 52, height: 52)
                .saturation(isGone ? 0 : 1)
                .opacity(isGone ? 0.5 : 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(node.displayName)
                    .font(.body.weight(.medium))
                    .foregroundStyle(isGone ? .secondary : .primary)
                Text("#\(node.dexNo) · \(node.category.displayName) · \(node.stateName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !node.note.isEmpty {
                    Text(node.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if isGone { GoneLabel() }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview("결과 있음") {
    SearchResultsView(catalog: Catalog(nodes: SampleData.nodes), query: "검은") { _ in nil }
        .padding()
}

#Preview("결과 없음") {
    SearchResultsView(catalog: Catalog(nodes: SampleData.nodes), query: "우산") { _ in nil }
        .padding()
}
