import SwiftUI

extension View {
    func saveErrorAlert(isPresented: Binding<Bool>) -> some View {
        alert("저장하지 못했다", isPresented: isPresented) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("잠시 뒤 다시 시도해 주세요.")
        }
    }
}
