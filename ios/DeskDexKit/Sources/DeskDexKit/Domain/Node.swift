import Foundation

/// 물건과 군집은 같은 타입이고 `kind`로 구분한다(design.md "노드").
public enum NodeKind: String, Codable, Equatable, Hashable, Sendable {
    case object
    case cluster
}

/// 손이 닿는 정도(scene-schema §7). 위치 신뢰도가 낮으면 저장하지 않아 `Node.zone`은 옵셔널이다.
public enum NodeZone: String, Codable, Equatable, Hashable, Sendable {
    case hot
    case warm
    case cold
}

/// 물건이 무엇에 얹혀 있는가. `off_desk`는 후처리에서 버려지므로 없다(scene-schema §5).
public enum NodeSupport: String, Codable, Equatable, Hashable, Sendable {
    case desk
    case raised
    case vertical
    case unknown
}

/// `gone`은 사용자가 확인 큐에서 누를 때만 붙는다. 파이프라인은 퇴장을 판정하지 않는다.
public enum NodeStatus: String, Codable, Equatable, Hashable, Sendable {
    case active
    case gone
}

/// `label == nil`만으로는 "아직 안 봄"과 "나중에로 미룸"을 구분할 수 없어 따로 둔다.
/// 명명 완주율(`NamingCompletion.rate`)의 분자다.
public enum LabelStatus: String, Codable, Equatable, Hashable, Sendable {
    case pending
    case confirmed
    case deferred
}

/// 이미지는 파일이 아니라 장면 + bbox 참조다. bbox를 고치면 재크롭이 공짜다.
/// crop_quality가 임계값 미만이면 `.derived` 대신 `.none`(실루엣)으로 남는다.
public enum NodeImage: Codable, Equatable, Sendable {
    case none
    case derived(sceneID: UUID, bbox: BoundingBox)
    case specimen(fileID: UUID)
}

/// design.md "노드" 스키마와 1:1인 순수 값 타입. 저장은 `PersistentNode`가 맡는다.
public struct Node: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID

    /// 최초 발견순. 절대 재정렬하지 않는다.
    public var dexNo: Int

    public var kind: NodeKind
    public var parentID: UUID?

    /// 사용자 확정 이름. `labelStatus == .confirmed`일 때만 채워진다.
    public var label: String?

    /// AI 추정 이름. 사용자가 고쳐도 지우지 않는다(모델 교체 시 정확도 비교용).
    public var labelAI: String

    public var labelStatus: LabelStatus
    public var category: NodeCategory
    public var zone: NodeZone?
    public var support: NodeSupport

    /// false면 개별 분리 시도 안 함 (케이블 뭉치처럼 나눠봐야 의미 없는 것).
    public var splittable: Bool

    /// 군집일 때 추정 개수. object는 항상 1.
    public var memberCount: Int

    /// 군집의 활동 한 단어 (예: 커피, 필기). object에서는 nil.
    public var activity: String?

    public var status: NodeStatus

    /// 연속 미검출 횟수. 올리는 판정은 장면 파싱 파이프라인의 몫이다.
    public var missedCount: Int

    /// `label_confidence < 0.40`(scene-schema §3). 명명 큐에서 앞에 온다.
    public var needsInput: Bool

    public var image: NodeImage

    /// 장면 크롭의 품질(0~1, scene-schema §4). 장면에서 나오지 않았거나 모르면 nil.
    public var cropQuality: Double?

    /// 표본이 되기 전 장면에서의 bbox. 표본도 크기순으로 놓으려고 남긴다. 장면에서 나오지 않았으면 nil.
    public var sceneBBox: BoundingBox?

    /// 자유 메모, 마크다운.
    public var note: String

    public var discoveredAt: Date
    public var departedAt: Date?

    public init(
        id: UUID = UUID(),
        dexNo: Int,
        kind: NodeKind,
        parentID: UUID? = nil,
        label: String? = nil,
        labelAI: String,
        labelStatus: LabelStatus = .pending,
        category: NodeCategory,
        zone: NodeZone? = nil,
        support: NodeSupport = .unknown,
        splittable: Bool = true,
        memberCount: Int = 1,
        activity: String? = nil,
        status: NodeStatus = .active,
        missedCount: Int = 0,
        needsInput: Bool = false,
        image: NodeImage = .none,
        cropQuality: Double? = nil,
        sceneBBox: BoundingBox? = nil,
        note: String = "",
        discoveredAt: Date = .now,
        departedAt: Date? = nil
    ) {
        self.id = id
        self.dexNo = dexNo
        self.kind = kind
        self.parentID = parentID
        self.label = label
        self.labelAI = labelAI
        self.labelStatus = labelStatus
        self.category = category
        self.zone = zone
        self.support = support
        self.splittable = splittable
        self.memberCount = memberCount
        self.activity = activity
        self.status = status
        self.missedCount = missedCount
        self.needsInput = needsInput
        self.image = image
        self.cropQuality = cropQuality
        self.sceneBBox = sceneBBox
        self.note = note
        self.discoveredAt = discoveredAt
        self.departedAt = departedAt
    }
}

extension Node {
    /// 크기 비교에 쓸 장면 bbox. 실루엣이거나 장면에서 나오지 않은 표본이면 nil.
    public var sizeBBox: BoundingBox? {
        switch image {
        case .none: return nil
        case let .derived(_, bbox): return bbox
        case .specimen: return sceneBBox
        }
    }

    /// 개별 촬영으로 표본을 얻는다. 이미지를 바꿀 때 이걸 거쳐야 장면 bbox가 남는다.
    public func captured(specimen fileID: UUID) -> Node {
        var node = self
        node.sceneBBox = sizeBBox ?? sceneBBox
        node.image = .specimen(fileID: fileID)
        return node
    }
}
