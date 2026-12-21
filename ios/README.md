# DeskDex iOS — 데이터 모델 + 명명 스와이프

`docs/design.md` 착수 순서 3번. `docs/scene-schema.md`(장면 파싱, 백엔드)와는
독립적으로 진행했다 — 이 단계는 노드가 이미 있다고 가정하고 저장·명명만
다룬다. 장면 촬영 → 노드 생성 파이프라인은 아직 없다.

## 검증 상태

| 위치 | 내용 | 검증 |
|---|---|---|
| `DeskDexKit/Sources/DeskDexKit/Domain/` | `Node`, `Scene`, `NamingQueue` 등. Foundation만 쓰는 순수 로직 | CI `swift test` (macOS·Linux) |
| `DeskDexKit/Tests/` | 위 로직의 XCTest | CI `swift test` |
| `DeskDexKit/Sources/DeskDexKit/Persistence/` | SwiftData `@Model` | CI 컴파일만 |
| `App/` | SwiftUI 화면 | CI 시뮬레이터 빌드(컴파일만). 동작은 맥에서 아래 체크리스트로 |

맥에서는 Xcode 없이도 도메인 테스트를 바로 돌릴 수 있다:

```sh
cd ios/DeskDexKit
swift test
```

## 빌드 — 수동 (XcodeGen을 못 쓸 때)

XcodeGen 설치 여부와 무관하게 되는 방법.

1. Xcode에서 새 프로젝트 → iOS → App. 이름 `DeskDex`, 인터페이스 SwiftUI,
   최소 배포 대상 **iOS 17** (SwiftData가 17부터라 이 밑으로는 안 된다)
2. 생성된 프로젝트에 기본으로 딸려오는 `DeskDexApp.swift`, `ContentView.swift`,
   `Assets.xcassets`, `Info.plist`를 지운다
3. 이 저장소의 `ios/App/` 폴더 전체를 프로젝트로 끌어넣는다 (Copy items if
   needed 체크)
4. File → Add Package Dependencies → Add Local → `ios/DeskDexKit` 선택해서
   로컬 패키지로 추가하고, 앱 타깃에 `DeskDexKit` 라이브러리를 링크한다
5. 빌드 (⌘B). 시뮬레이터로 실행 (⌘R)

## 빌드 — XcodeGen (권장)

CI가 매번 이 경로로 빌드한다. 위의 수동 절차는 XcodeGen을 쓸 수 없을 때만.

```sh
brew install xcodegen   # 없다면
cd ios
xcodegen generate
open DeskDex.xcodeproj
```

## 실제로 확인해야 할 것 (Xcode가 열리면)

컴파일 자체가 첫 관문이다. 그다음 눈으로:

- [ ] 앱을 켜면 명명 스와이프가 바로 뜬다 (`SampleData`가 자동으로 시드된다)
- [ ] `#1 흰색 원통형 물체`처럼 "확인 필요" 배지 붙은 게 먼저 나온다
      (`needs_input` 우선순위)
- [ ] 카드를 오른쪽으로 밀면 다음 카드로 넘어간다
- [ ] "나중에"를 누르면 그 카드가 없어지지 않고 큐 뒤로 간다
- [ ] 이름 칸을 고친 채로 "맞음"을 누르면 고친 이름으로 저장된다
      (`labelAI`가 아니라)
- [ ] 앱을 껐다 켜도 확정한 것들은 그대로다 (SwiftData 영속화 확인)
- [ ] 큐를 다 비우면 "이번 명명 큐를 다 봤다" 화면이 뜬다

이 체크리스트는 CI로 확인되지 않는다. 화면을 바꾸는 PR은 `needs-mac` 이슈로 오너에게
넘긴다([docs/TEAM.md](../docs/TEAM.md) §5).

## 알려진 갭 (일부러 남긴 것)

- **실제 사진 로딩이 없다.** `NodeImage.derived`/`.specimen` 카드도 지금은
  `SilhouetteView` 자리표시자로 뜬다. 장면 파일 저장·크롭 파이프라인이
  아직 없어서다.
- **실루엣이 진짜 bbox 모양이 아니다.** `docs/design.md`는 "bbox 형태를 채운
  단색 실루엣"이라고 했는데, `Node.image`의 `.none` 케이스는 bbox를 들고
  있지 않는다 (`{ type: 'none' }`). `SilhouetteView.swift` 코드 주석 참조.
- **도감 화면이 없다.** 착수 순서 4번. 지금은 앱을 켜면 명명 스와이프가
  루트다.
- **유령 노드, 퇴장 확인 큐 UI가 없다.** 데이터 모델(`NodeStatus`,
  `missedCount`)은 있지만 그걸 다루는 화면은 아직 없다.
