# DeskDex iOS — 데이터 모델 + 명명 스와이프 + 도감

`docs/design.md` 착수 순서 3·4번. `docs/scene-schema.md`(장면 파싱, 백엔드)와는
독립적으로 진행했다 — 이 단계는 노드가 이미 있다고 가정하고 저장·명명·도감
표시만 다룬다. 장면 촬영 → 노드 생성 파이프라인은 아직 없다.

## 검증 상태

| 위치 | 내용 | 검증 |
|---|---|---|
| `DeskDexKit/Sources/DeskDexKit/Domain/` | `Node`, `Scene`, `Catalog`, `NamingQueue` 등. Foundation만 쓰는 순수 로직 | CI `swift test` (macOS·Linux) |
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

샘플은 저장소가 비어 있을 때만 시드된다. 이전 빌드를 깔았던 기기라면 앱을 지우고
다시 설치해야 새 샘플(표본·군집 소속·퇴장)이 보인다.

### 도감 (홈)

- [ ] 앱을 켜면 도감이 뜨고 샘플 카드가 보인다 (활성 9장, 퇴장 2장)
- [ ] 카드 3상태가 한눈에 구분된다: 미기록(#6, #9 회색 실루엣) / 파생(#1~#5 각진
      저채도 크롭) / 표본(#7, #8 흰 테두리 컬러)
- [ ] 상단에 `2/9 표본 확보`와 진행 막대가 보인다
- [ ] "군집순"을 누르면 `필기 · 검은 펜꽂이` 아래 #3, #8, #9가 모이고 나머지는
      "군집 없음"으로 간다. "도감번호순"으로 되돌아온다
- [ ] "퇴장" 탭에 #10, #11이 회색 + "퇴장" 라벨로 보인다
- [ ] "이름 붙일 카드 5장"을 누르면 명명 스와이프가 열린다. 확정·미루기를 섞어
      한 뒤 "닫기"를 누르면 바뀐 이름과 "나중에" 표시, 남은 장수가 바로 반영된다
- [ ] 앱을 껐다 켜도 그 결과가 그대로다 (SwiftData 영속화)
- [ ] 모두 확정하면 "이름 붙일 카드" 버튼이 사라진다
- [ ] 다크 모드와 큰 글자 크기에서도 카드가 깨지지 않는다

### 명명 스와이프

- [ ] `#1 흰색 원통형 물체`처럼 "확인 필요" 배지 붙은 게 먼저 나온다
      (`needs_input` 우선순위)
- [ ] 카드를 오른쪽으로 밀면 다음 카드로 넘어간다
- [ ] "나중에"를 누르면 그 카드가 없어지지 않고 큐 뒤로 간다
- [ ] 이름 칸을 고친 채로 "맞음"을 누르면 고친 이름으로 저장된다
      (`labelAI`가 아니라)
- [ ] 앱을 껐다 켜도 확정한 것들은 그대로다 (SwiftData 영속화 확인)
- [ ] 큐를 다 비우면 "이번 명명 큐를 다 봤다" 화면이 뜨고 "도감으로"로 돌아간다

이 체크리스트는 CI로 확인되지 않는다. 화면을 바꾸는 PR은 `needs-mac` 이슈로 오너에게
넘긴다([docs/TEAM.md](../docs/TEAM.md) §5).

## 알려진 갭 (일부러 남긴 것)

- **실제 사진 로딩이 없다.** `NodeImage.derived`/`.specimen` 카드도 지금은
  자리표시자로 뜬다(명명은 `SilhouetteView`, 도감은 상태별 도형). 장면 파일 저장·크롭 파이프라인이
  아직 없어서다.
- **실루엣이 진짜 bbox 모양이 아니다.** `docs/design.md`는 "bbox 형태를 채운
  단색 실루엣"이라고 했는데, `Node.image`의 `.none` 케이스는 bbox를 들고
  있지 않는다 (`{ type: 'none' }`). `SilhouetteView.swift` 코드 주석 참조.
- **도감에 장소 필터와 단기 하위 목표가 없다.** 장소는 `Scene`에만 있고 노드에서
  찾아갈 길이 `.derived` 이미지뿐이라, 촬영 파이프라인이 생긴 뒤에 붙인다.
- **유령 노드, 퇴장 확인 큐 UI가 없다.** 데이터 모델(`NodeStatus`,
  `missedCount`)은 있지만 그걸 다루는 화면은 아직 없다.
