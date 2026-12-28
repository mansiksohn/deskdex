import Foundation

/// 정규화 bbox(0~1, 좌상단 원점). 유효성은 파싱 후처리(scene-schema §5)가 보장하고
/// 여기서는 검사하지 않는다.
public struct BoundingBox: Codable, Equatable, Hashable, Sendable {
    public var x0: Double
    public var y0: Double
    public var x1: Double
    public var y1: Double

    public init(x0: Double, y0: Double, x1: Double, y1: Double) {
        self.x0 = x0
        self.y0 = y0
        self.x1 = x1
        self.y1 = y1
    }

    public var width: Double { x1 - x0 }
    public var height: Double { y1 - y0 }
    public var area: Double { max(0, width) * max(0, height) }
}
