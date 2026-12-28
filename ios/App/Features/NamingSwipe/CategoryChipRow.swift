import SwiftUI
import DeskDexKit

/// 카테고리 칩. 드롭다운 대신 탭 한 번으로 끝나게 했다(조각당 2초 목표).
struct CategoryChipRow: View {
    @Binding var selection: NodeCategory

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NodeCategory.allCases) { category in
                    let isSelected = category == selection
                    Button {
                        selection = category
                    } label: {
                        Text(category.displayName)
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background {
                                Capsule()
                                    .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.08))
                            }
                            .foregroundStyle(isSelected ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

#Preview {
    CategoryChipRow(selection: .constant(.drinkware))
}
