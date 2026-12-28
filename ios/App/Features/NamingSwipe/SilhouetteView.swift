import SwiftUI
import DeskDexKit

/// 이미지 자리표시자. 카테고리별 비율만 다른 블롭이고 bbox 모양은 아니다(CURRENT.md §4 알려진 갭).
struct SilhouetteView: View {
    var category: NodeCategory

    var body: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color.primary.opacity(0.16))
            .aspectRatio(category.placeholderAspectRatio, contentMode: .fit)
    }
}

extension NodeCategory {
    /// 사진 대신 그리는 자리표시자의 가로/세로 비율.
    var placeholderAspectRatio: CGFloat {
        switch self {
        case .display, .book, .paper, .textile: return 0.75
        case .cablePower, .writing: return 1.6
        default: return 1.0
        }
    }
}

#Preview {
    SilhouetteView(category: .drinkware)
        .padding()
}
