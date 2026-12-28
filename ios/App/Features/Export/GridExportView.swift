import SwiftUI
import DeskDexKit

/// 렌더링한 PNG를 그대로 미리보기로 쓴다. 보이는 것과 공유되는 것이 같다.
struct GridExportView: View {
    var export: GridExport

    @State private var output: Output?
    @State private var hasFailed = false

    private struct Output {
        var image: UIImage
        var url: URL
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if export.nodes.isEmpty {
                    ContentUnavailableView(
                        "격자에 넣을 카드가 없다",
                        systemImage: "square.grid.3x3",
                        description: Text("사진이 있는 카드가 생기면 여기에 모인다.")
                    )
                } else if let output {
                    preview(output)
                } else if hasFailed {
                    ContentUnavailableView("이미지를 만들지 못했다", systemImage: "exclamationmark.triangle")
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                }

                exclusionSummary
            }
            .padding(16)
        }
        .task { render() }
    }

    @ViewBuilder
    private func preview(_ output: Output) -> some View {
        Image(uiImage: output.image)
            .resizable()
            .scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityLabel("크기순 격자, 카드 \(export.nodes.count)장")

        ShareLink(
            item: output.url,
            preview: SharePreview("책상도감", image: Image(uiImage: output.image))
        ) {
            Label("PNG 저장·공유", systemImage: "square.and.arrow.up")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
    }

    @ViewBuilder
    private var exclusionSummary: some View {
        if !export.excluded.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("카드 \(export.nodes.count)장 포함, \(export.excluded.count)장 제외")
                    .font(.headline)
                ForEach(GridExport.ExclusionReason.allCases, id: \.self) { reason in
                    let count = export.excludedCount(reason)
                    if count > 0 {
                        Text("\(reason.displayName) \(count)장")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @MainActor
    private func render() {
        guard output == nil, !export.nodes.isEmpty else { return }
        let canvas = GridCanvas(export: export)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = canvas.renderScale
        guard let image = renderer.uiImage, let png = image.pngData(),
              let url = try? ExportFiles.write(png: png) else {
            hasFailed = true
            return
        }
        output = Output(image: image, url: url)
    }
}

/// PNG로 굽는 격자. 공유용이라 이름과 번호는 넣지 않고, 다크 모드에서도 같은 밝은 바탕을 쓴다.
private struct GridCanvas: View {
    var export: GridExport

    private let cell: CGFloat = 96
    private let gap: CGFloat = 20
    private let margin: CGFloat = 28

    private var width: CGFloat {
        let columns = CGFloat(export.layout.columns)
        return columns * cell + max(columns - 1, 0) * gap + margin * 2
    }

    /// 카드가 적어도 가로 1080px은 되고, 많아도 4096px을 넘지 않는다.
    var renderScale: CGFloat {
        min(max(1080, width * 3), 4096) / width
    }

    var body: some View {
        VStack(alignment: .leading, spacing: gap) {
            ForEach(Array(export.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: gap) {
                    ForEach(row) { node in
                        CatalogArtworkView(image: node.image, category: node.category)
                            .frame(width: cell, height: cell)
                    }
                }
            }
        }
        .padding(margin)
        .frame(width: width, alignment: .leading)
        .background(Color(white: 0.93))
        .environment(\.colorScheme, .light)
    }
}

private extension GridExport.ExclusionReason {
    var displayName: String {
        switch self {
        case .gone: return "퇴장한 물건"
        case .noImage: return "사진이 없는 카드"
        case .lowCropQuality: return "사진이 흐릿하거나 가려진 카드"
        }
    }
}

#Preview {
    GridExportView(export: GridExport(nodes: SampleData.nodes))
}
