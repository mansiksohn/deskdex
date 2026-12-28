import SwiftUI
import DeskDexKit

/// 내보내기 시트. 공유용 격자(PNG)와 기록용 마크다운을 나눠 보여 준다.
struct ExportView: View {
    var catalog: Catalog

    @Environment(\.dismiss) private var dismiss
    @State private var format: Format = .grid

    private enum Format: Hashable {
        case grid
        case markdown
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("형식", selection: $format) {
                    Text("그리드").tag(Format.grid)
                    Text("마크다운").tag(Format.markdown)
                }
                .pickerStyle(.segmented)
                .padding(16)

                switch format {
                case .grid:
                    GridExportView(export: GridExport(nodes: catalog.active + catalog.gone))
                case .markdown:
                    MarkdownExportView(files: MarkdownExport.files(for: catalog.active + catalog.gone))
                }
            }
            .navigationTitle("내보내기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    ExportView(catalog: Catalog(nodes: SampleData.nodes))
}
