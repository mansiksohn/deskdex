import Foundation
#if canImport(SwiftData)
import SwiftData

/// `Scene`의 SwiftData 저장 형태. 배열 필드는 JSON `Data`로 저장한다(DECISIONS.md "SwiftData 저장").
@Model
public final class PersistentScene {
    @Attribute(.unique) public var id: UUID
    public var capturedAt: Date
    public var place: String
    public var imageFileID: UUID
    public var surfaceBBoxX0: Double
    public var surfaceBBoxY0: Double
    public var surfaceBBoxX1: Double
    public var surfaceBBoxY1: Double

    public var captureAngleRaw: String
    public var surfaceRatio: Double
    public var positionConfidence: Double
    public var captureIssuesJSON: Data // [CaptureIssue] 인코딩

    public var screenMasksJSON: Data // [ScreenMask] 인코딩

    public init(scene: Scene) {
        id = scene.id
        capturedAt = scene.capturedAt
        place = scene.place
        imageFileID = scene.imageFileID
        surfaceBBoxX0 = scene.surfaceBBox.x0
        surfaceBBoxY0 = scene.surfaceBBox.y0
        surfaceBBoxX1 = scene.surfaceBBox.x1
        surfaceBBoxY1 = scene.surfaceBBox.y1
        captureAngleRaw = scene.captureQuality.angle.rawValue
        surfaceRatio = scene.captureQuality.surfaceRatio
        positionConfidence = scene.captureQuality.positionConfidence
        captureIssuesJSON = (try? JSONEncoder().encode(scene.captureQuality.issues)) ?? Data()
        screenMasksJSON = (try? JSONEncoder().encode(scene.screenMasks)) ?? Data()
    }

    public func toDomain() -> Scene {
        let issues = (try? JSONDecoder().decode([CaptureIssue].self, from: captureIssuesJSON)) ?? []
        let masks = (try? JSONDecoder().decode([ScreenMask].self, from: screenMasksJSON)) ?? []
        return Scene(
            id: id,
            capturedAt: capturedAt,
            place: place,
            imageFileID: imageFileID,
            surfaceBBox: BoundingBox(x0: surfaceBBoxX0, y0: surfaceBBoxY0, x1: surfaceBBoxX1, y1: surfaceBBoxY1),
            captureQuality: CaptureQuality(
                angle: CaptureAngle(rawValue: captureAngleRaw) ?? .oblique,
                surfaceRatio: surfaceRatio,
                positionConfidence: positionConfidence,
                issues: issues
            ),
            screenMasks: masks
        )
    }
}
#endif
