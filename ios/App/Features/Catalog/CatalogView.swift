import SwiftUI
import DeskDexKit

/// 도감(홈). 저장소를 모르고 `Catalog`만 그린다.
struct CatalogView: View {
    var catalog: Catalog
    var onStartNaming: () -> Void
    var onAddGhost: (String) throws -> Node?
    var onUpdate: NodeUpdate

    @State private var query = ""
    @State private var isExporting = false
    @State private var isCheckingDepartures = false
    @State private var tab: Tab = .active
    @State private var order: CatalogOrder = .dexNo

    private enum Tab: Hashable {
        case active
        case gone
    }

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12, alignment: .top)]

    private var departureCandidates: [Node] {
        DepartureQueue.candidates(in: catalog.active)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if NodeSearch.normalized(query).isEmpty {
                        catalogContent
                    } else {
                        SearchResultsView(catalog: catalog, query: query, onAddGhost: onAddGhost)
                    }
                }
                .padding(16)
            }
            .navigationTitle("책상도감")
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "그거 어디 뒀더라"
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("내보내기", systemImage: "square.and.arrow.up") {
                        isExporting = true
                    }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let node = (catalog.active + catalog.gone).first(where: { $0.id == id }) {
                    NodeDetailView(node: node, onUpdate: onUpdate)
                }
            }
            .sheet(isPresented: $isExporting) {
                ExportView(catalog: catalog)
            }
            .sheet(isPresented: $isCheckingDepartures) {
                DepartureQueueView(nodes: departureCandidates, onUpdate: onUpdate)
            }
        }
    }

    @ViewBuilder
    private var catalogContent: some View {
        Picker("도감 구분", selection: $tab) {
            Text("도감 \(catalog.active.count)").tag(Tab.active)
            Text("퇴장 \(catalog.gone.count)").tag(Tab.gone)
        }
        .pickerStyle(.segmented)

        switch tab {
        case .active: activeContent
        case .gone: goneContent
        }
    }

    @ViewBuilder
    private var activeContent: some View {
        progressHeader

        if !catalog.namingCandidates.isEmpty {
            entryButton(
                "이름 붙일 카드 \(catalog.namingCandidates.count)장",
                systemImage: "rectangle.stack",
                action: onStartNaming
            )
        }

        if !departureCandidates.isEmpty {
            entryButton(
                "아직 있나요? 확인할 카드 \(departureCandidates.count)장",
                systemImage: "questionmark.circle"
            ) {
                isCheckingDepartures = true
            }
        }

        if catalog.active.isEmpty {
            ContentUnavailableView("아직 기록한 물건이 없다", systemImage: "square.dashed")
        } else {
            Picker("정렬", selection: $order.animation()) {
                ForEach(CatalogOrder.allCases) { order in
                    Text(order.displayName).tag(order)
                }
            }
            .pickerStyle(.segmented)

            ForEach(catalog.sections(by: order)) { section in
                VStack(alignment: .leading, spacing: 12) {
                    if order == .cluster {
                        Text(section.title)
                            .font(.headline)
                    }
                    grid(section.nodes)
                }
            }
        }
    }

    @ViewBuilder
    private var goneContent: some View {
        if catalog.gone.isEmpty {
            ContentUnavailableView("퇴장한 물건이 없다", systemImage: "archivebox")
        } else {
            grid(catalog.gone)
        }
    }

    private var progressHeader: some View {
        let progress = catalog.progress
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(progress.collected)/\(progress.total) 표본 확보")
                .font(.title3.weight(.semibold).monospacedDigit())
            ProgressView(value: progress.fraction)
                .accessibilityHidden(true)
        }
    }

    private func entryButton(
        _ title: String, systemImage: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: systemImage)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.bordered)
    }

    private func grid(_ nodes: [Node]) -> some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
            ForEach(nodes) { node in
                NavigationLink(value: node.id) {
                    CatalogCardView(node: node)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private extension CatalogOrder {
    var displayName: String {
        switch self {
        case .dexNo: return "도감번호순"
        case .cluster: return "군집순"
        }
    }
}

private extension CatalogSection {
    var title: String {
        guard let cluster else { return "군집 없음" }
        guard let activity = cluster.activity else { return cluster.displayName }
        return "\(activity) · \(cluster.displayName)"
    }
}

#Preview {
    CatalogView(
        catalog: Catalog(nodes: SampleData.nodes),
        onStartNaming: {},
        onAddGhost: { _ in nil },
        onUpdate: { _, _ in }
    )
}
