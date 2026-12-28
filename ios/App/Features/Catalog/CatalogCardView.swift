import SwiftUI
import DeskDexKit

/// 도감 카드 한 장. 퇴장 카드는 이미지 상태와 무관하게 회색으로 덮고 라벨을 붙인다.
struct CatalogCardView: View {
    var node: Node

    private var isGone: Bool { node.status == .gone }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    CatalogArtworkView(image: node.image, category: node.category)
                        .padding(12)
                }
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                }
                .saturation(isGone ? 0 : 1)
                .opacity(isGone ? 0.5 : 1)
                .overlay(alignment: .topTrailing) {
                    if isGone { GoneLabel().padding(6) }
                }

            HStack(spacing: 4) {
                Text("#\(node.dexNo)")
                    .monospacedDigit()
                if node.kind == .cluster {
                    Text("· \(node.memberCount)개")
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)

            Text(node.displayName)
                .font(.caption.weight(.medium))
                .foregroundStyle(isNamed && !isGone ? .primary : .secondary)
                .lineLimit(2)

            if !isNamed && !isGone {
                Text(node.labelStatus == .deferred ? "나중에" : "이름 미확정")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            } else if node.isGhost && !isGone {
                Text("찾는 중")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(node.stateName)
    }

    private var isNamed: Bool { node.labelStatus == .confirmed }
}

struct GoneLabel: View {
    var body: some View {
        Text("퇴장")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color.gray))
    }
}

/// 이미지 3상태의 자리표시자(사진 로딩 없음, CURRENT.md §4).
/// 미기록은 단색 실루엣, 파생은 각진 저채도 크롭, 표본은 흰 테두리를 두른 컬러 누끼.
struct CatalogArtworkView: View {
    var image: NodeImage
    var category: NodeCategory

    var body: some View {
        switch image {
        case .none:
            SilhouetteView(category: category)
        case .derived:
            Rectangle()
                .fill(category.placeholderTint.gradient)
                .saturation(0.25)
                .overlay {
                    Image(systemName: "photo")
                        .foregroundStyle(.white.opacity(0.8))
                }
                .aspectRatio(category.placeholderAspectRatio, contentMode: .fit)
        case .specimen:
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(category.placeholderTint.gradient)
                .strokeBorder(.white, lineWidth: 3)
                .aspectRatio(category.placeholderAspectRatio, contentMode: .fit)
                .shadow(color: .black.opacity(0.25), radius: 5, y: 3)
        }
    }
}

private extension NodeCategory {
    /// 카테고리마다 다른 색상(hue)을 고르게 나눠 준다.
    var placeholderTint: Color {
        let all = NodeCategory.allCases
        let index = all.firstIndex(of: self) ?? 0
        return Color(hue: Double(index) / Double(all.count), saturation: 0.7, brightness: 0.85)
    }
}

extension Node {
    /// 카드 상태의 화면 이름.
    var stateName: String {
        switch image {
        case .none: return isGhost ? "찾는 중" : "미기록"
        case .derived: return "파생"
        case .specimen: return "표본"
        }
    }
}

#Preview {
    HStack(alignment: .top) {
        ForEach([SampleData.nodes[5], SampleData.nodes[1], SampleData.nodes[6], SampleData.nodes[9]]) { node in
            CatalogCardView(node: node)
        }
    }
    .padding()
}
