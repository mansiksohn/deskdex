import Foundation
import DeskDexKit

/// 저장된 최신 값에 변경을 적용한다. 화면이 들고 있던 옛 값으로 다른 필드를 덮어쓰지 않는다.
typealias NodeUpdate = (_ id: UUID, _ change: (Node) -> Node) throws -> Void
