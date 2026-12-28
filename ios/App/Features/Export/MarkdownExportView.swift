import SwiftUI
import DeskDexKit

/// 물건마다 `.md` 파일 하나. 목록에서 내용을 미리 보고 한 번에 공유한다.
struct MarkdownExportView: View {
    var files: [MarkdownFile]

    @State private var urls: [URL] = []
    @State private var hasFailed = false

    var body: some View {
        if files.isEmpty {
            ContentUnavailableView("내보낼 물건이 없다", systemImage: "doc.text")
        } else {
            List {
                Section {
                    if hasFailed {
                        Label("파일을 만들지 못했다", systemImage: "exclamationmark.triangle")
                    } else {
                        ShareLink(items: urls) {
                            Label("파일 \(files.count)개 저장·공유", systemImage: "square.and.arrow.up")
                        }
                        .disabled(urls.isEmpty)
                    }
                } footer: {
                    Text("퇴장한 물건과 찾는 중인 물건도 들어 있다. 사진 파일은 아직 함께 나가지 않는다.")
                }

                Section("미리보기") {
                    ForEach(files) { file in
                        DisclosureGroup(file.name) {
                            Text(verbatim: file.contents)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            .task { writeFiles() }
        }
    }

    private func writeFiles() {
        guard urls.isEmpty else { return }
        do {
            urls = try ExportFiles.write(files)
        } catch {
            hasFailed = true
        }
    }
}

#Preview {
    MarkdownExportView(files: MarkdownExport.files(for: SampleData.nodes))
}
