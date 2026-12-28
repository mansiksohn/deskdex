import SwiftUI
import DeskDexKit

/// 명명 스와이프. 오른쪽으로 밀거나 맞음/나중에 두 버튼뿐이고, 이름 칸을 고친 채 "맞음"이 곧 수정이다.
struct NamingSwipeView: View {
    @ObservedObject var viewModel: NamingSwipeViewModel
    var onClose: () -> Void
    @State private var dragOffset: CGSize = .zero

    private let confirmThreshold: CGFloat = 120

    var body: some View {
        VStack(spacing: 24) {
            header

            if let node = viewModel.current {
                NamingCardView(node: node, draftLabel: $viewModel.draftLabel)
                    .offset(dragOffset)
                    .rotationEffect(.degrees(Double(dragOffset.width / 20)))
                    .gesture(dragGesture)
                    .id(node.id)

                CategoryChipRow(selection: $viewModel.draftCategory)

                actionButtons
            } else {
                emptyState
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 24)
    }

    private var header: some View {
        HStack {
            Text("명명 스와이프")
                .font(.headline)
            Spacer()
            Text("\(viewModel.remainingCount)개 남음")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("닫기", action: onClose)
                .padding(.leading, 8)
        }
        .padding(.horizontal, 20)
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.spring()) { viewModel.postpone() }
            } label: {
                Label("나중에", systemImage: "clock.arrow.circlepath")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                confirm()
            } label: {
                Label("맞음", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 20)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(.green)
            Text("이번 명명 큐를 다 봤다")
                .font(.headline)
            Button("도감으로", action: onClose)
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation
            }
            .onEnded { value in
                if value.translation.width > confirmThreshold {
                    confirm()
                } else {
                    withAnimation(.spring()) { dragOffset = .zero }
                }
            }
    }

    private func confirm() {
        viewModel.confirm()
        dragOffset = .zero
    }
}

#Preview {
    NamingSwipeView(
        viewModel: NamingSwipeViewModel(
            candidates: Catalog(nodes: SampleData.nodes).namingCandidates,
            onCommit: { _ in }
        ),
        onClose: {}
    )
}
