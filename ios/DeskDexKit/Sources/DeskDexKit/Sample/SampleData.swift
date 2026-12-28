import Foundation

/// 미리보기·수동 QA용 고정 데이터. 실제 책상 사진(scene-schema §11)에 찍힌 물건으로 골랐다.
public enum SampleData {
    public static let scene = Scene(
        place: "office",
        imageFileID: UUID(),
        surfaceBBox: BoundingBox(x0: 0.02, y0: 0.15, x1: 0.98, y1: 0.95),
        captureQuality: CaptureQuality(
            angle: .oblique,
            surfaceRatio: 0.62,
            positionConfidence: 0.7,
            issues: []
        ),
        screenMasks: [
            ScreenMask(bbox: BoundingBox(x0: 0.35, y0: 0.1, x1: 0.7, y1: 0.55), kind: "monitor", confidence: 0.95),
        ]
    )

    private static let penHolderID = UUID()

    public static let nodes: [Node] = [
        // needsInput 예시 — 색만 보고는 정체를 모르는 것. 크롭 품질이 낮아 그리드에서 빠진다.
        Node(
            dexNo: 1,
            kind: .object,
            labelAI: "흰색 원통형 물체",
            category: .unknown,
            zone: .warm,
            support: .desk,
            needsInput: true,
            image: .derived(sceneID: scene.id, bbox: BoundingBox(x0: 0.05, y0: 0.55, x1: 0.12, y1: 0.7)),
            cropQuality: 0.52
        ),
        Node(
            dexNo: 2,
            kind: .object,
            labelAI: "민트색 티팟",
            category: .drinkware,
            zone: .hot,
            support: .desk,
            image: .derived(sceneID: scene.id, bbox: BoundingBox(x0: 0.28, y0: 0.6, x1: 0.4, y1: 0.78)),
            cropQuality: 0.88
        ),
        Node(
            id: penHolderID,
            dexNo: 3,
            kind: .cluster,
            labelAI: "검은 펜꽂이",
            category: .writing,
            zone: .hot,
            support: .desk,
            memberCount: 12,
            activity: "필기",
            image: .derived(sceneID: scene.id, bbox: BoundingBox(x0: 0.02, y0: 0.35, x1: 0.14, y1: 0.6)),
            cropQuality: 0.81
        ),
        Node(
            dexNo: 4,
            kind: .object,
            labelAI: "파티션에 기댄 SF 명예의 전당",
            category: .book,
            zone: .cold,
            support: .vertical,
            missedCount: 3, // "아직 있나요?" 확인 큐 예시
            image: .derived(sceneID: scene.id, bbox: BoundingBox(x0: 0.02, y0: 0.02, x1: 0.14, y1: 0.15)),
            cropQuality: 0.74
        ),
        Node(
            dexNo: 5,
            kind: .object,
            label: "회색 접이식 노트북 거치대",
            labelAI: "검은 노트북 거치대",
            labelStatus: .confirmed,
            category: .storage,
            zone: .hot,
            support: .raised,
            missedCount: 4,
            image: .derived(sceneID: scene.id, bbox: BoundingBox(x0: 0.62, y0: 0.5, x1: 0.85, y1: 0.7)),
            cropQuality: 0.93
        ),
        // 이미지가 없는 예시 — crop_quality 미달로 실루엣만 있는 상태.
        Node(
            dexNo: 6,
            kind: .object,
            labelAI: "멀티탭",
            category: .cablePower,
            support: .raised,
            needsInput: true,
            image: .none
        ),
        // 개별 촬영까지 끝난 표본.
        Node(
            dexNo: 7,
            kind: .object,
            label: "고양이 머그",
            labelAI: "흰색 머그컵",
            labelStatus: .confirmed,
            category: .drinkware,
            zone: .hot,
            support: .desk,
            image: .specimen(fileID: UUID()),
            sceneBBox: BoundingBox(x0: 0.44, y0: 0.62, x1: 0.54, y1: 0.8),
            note: "도쿄 여행에서 샀다"
        ),
        // 펜꽂이 군집에서 따로 기록한 물건 둘.
        Node(
            dexNo: 8,
            kind: .object,
            parentID: penHolderID,
            label: "파란 만년필",
            labelAI: "파란 펜",
            labelStatus: .confirmed,
            category: .writing,
            zone: .hot,
            support: .raised,
            image: .specimen(fileID: UUID()),
            sceneBBox: BoundingBox(x0: 0.05, y0: 0.36, x1: 0.07, y1: 0.52)
        ),
        Node(
            dexNo: 9,
            kind: .object,
            parentID: penHolderID,
            label: "15cm 자",
            labelAI: "투명 자",
            labelStatus: .confirmed,
            category: .tool,
            zone: .hot,
            support: .raised,
            image: .none
        ),
        // 퇴장 — 번호는 유지된다.
        Node(
            dexNo: 10,
            kind: .object,
            label: "낡은 유선 마우스",
            labelAI: "검은 마우스",
            labelStatus: .confirmed,
            category: .input,
            status: .gone,
            image: .specimen(fileID: UUID()),
            sceneBBox: BoundingBox(x0: 0.72, y0: 0.72, x1: 0.79, y1: 0.82),
            departedAt: .now
        ),
        Node(
            dexNo: 11,
            kind: .object,
            label: "다 쓴 탁상 달력",
            labelAI: "탁상 달력",
            labelStatus: .confirmed,
            category: .paper,
            status: .gone,
            image: .derived(sceneID: scene.id, bbox: BoundingBox(x0: 0.72, y0: 0.2, x1: 0.84, y1: 0.36)),
            cropQuality: 0.70,
            departedAt: .now
        ),
    ]
}
