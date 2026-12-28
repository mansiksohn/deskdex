# DeskDex (책상도감) — 현재 상태 (CURRENT.md)

지금 무엇이 되어 있는지만 적는다. 덮어쓰는 문서이고 300줄을 넘기지 않는다(`tools/docs_lint.py`가 검사).
왜 이렇게 됐나는 [DECISIONS.md](DECISIONS.md), 제품의 이유는 [WHY.md](WHY.md), 설계는 [design.md](design.md).

## 1. 한 줄 요약

책상 사진 한 장 → VLM 파싱 → 노드 일괄 생성 → 명명 스와이프 → 도감 / 검색 / 그리드 내보내기.
플랫폼은 iOS 네이티브(SwiftUI + SwiftData, iOS 17+). 누끼는 온디바이스 Vision, 장면 파싱만
백엔드(Gemini) 경유. 지금은 v0 착수 단계다.

## 2. 착수 순서와 진행 상태

순서 자체는 [design.md](design.md) 하단.

| # | 작업 | 상태 |
|---|---|---|
| 1 | 누끼 손검증 — 물건 10개로 카드 톤 확인 | 미착수. 실물 사진 필요 |
| 2 | 장면 파싱 프롬프트 + 스키마 고정 | 실측 1차 합격(§3). 매칭 정확도·안정성 측정이 남음 |
| 3 | 데이터 모델 + 명명 스와이프 (`ios/`) | 코드 작성 완료. CI에서 `DeskDexKit` 테스트와 앱 시뮬레이터 빌드 통과(§4). 화면 동작은 맥에서 미확인 |
| 4 | 도감 화면 | 코드 작성 완료. 앱의 홈이고 명명 스와이프는 여기서 연다(§4). 화면 동작은 맥에서 미확인 |
| 5 | 검색 | 코드 작성 완료. 도감 홈의 검색창에서 찾고, 결과가 없으면 유령 노드를 만든다(§4). 화면 동작은 맥에서 미확인 |
| 6 | 그리드 내보내기 | 코드 작성 완료. 도감 툴바의 "내보내기"에서 크기순 격자 PNG와 물건별 마크다운을 공유한다(§4). 화면 동작은 맥에서 미확인 |

## 3. 장면 파싱 (`tools/`, 백엔드 실험)

- 백엔드는 Gemini `gemini-3.6-flash`(`google-genai` SDK). 키는 환경변수 `GEMINI_API_KEY` 또는 루트 `.env`.
- 스키마·프롬프트·합격선의 원본은 [scene-schema.md](scene-schema.md)이고 `parse_scene.py`가 직접 읽는다.
- 2026-09-02 사무실 책상 사진 2장(정면·top_down) 실측: §9 지표 다섯 개 전부 합격
  (재현율 100%, 라벨 정확도 93~100%, bbox 합격률 100%, 허위 0, unknown 0%). 결과는 `runs/2026-09-02/`,
  세부는 [scene-schema §16](scene-schema.md).
- 정리 브리프 프로토타입 `tools/scene_brief.py`: `*.raw.json`을 AI 정리 상담·견적 참고용 마크다운으로 바꾼다(v0 범위 밖의 검증용).
  실측 2장으로 확인한 갭: `sediment`·`trash` 신호가 0건이라 "무엇부터 치울까"의 근거가 약하고, 서랍 속·사용 빈도·물건 크기는
  스키마에 없다. 틀린 이름(뽀모도로 타이머→탁상시계)은 그대로 잘못된 조언이 된다. 여러 각도 사진의 같은 물건은 짝짓지 못해 개수를 범위로만 적는다. 회사명이 섞이는 `distinguishing_features`는 옮기지 않는다.
- 남은 것: 재촬영 간 노드 매칭 정확도, 같은 사진 반복 호출 안정성, 다른 책상(집·카페) 사진.

실행 절차는 [README](../README.md)의 "장면 파싱 검증 돌리기".

## 4. iOS (`ios/`)

| 위치 | 내용 | 검증 |
|---|---|---|
| `DeskDexKit/Sources/DeskDexKit/Domain/` | `Node`, `Scene`, `Catalog`(활성/퇴장 분리, 정렬, 진행률), `NodeSearch`, `GhostNode`(이름만 있는 카드 생성·판별), `GridExport`(그리드 대상·크기순·격자), `MarkdownExport`, `DepartureQueue`(퇴장 확인 대상·유지/퇴장/복귀), `NodeEditing`, `NamingQueue`, `BoundingBox`, `NodeCategory`. Foundation만 사용 | CI `swift test`(macOS·Linux 둘 다) |
| `DeskDexKit/Tests/` | `CatalogTests`, `NodeSearchTests`, `GhostNodeTests`, `GridExportTests`, `MarkdownExportTests`, `DepartureQueueTests`, `NodeEditingTests`, `NamingQueueTests`, `NodeCodableTests` (79개), `PersistentNodeTests` (2개, macOS만) | CI `swift test`(macOS·Linux 둘 다) |
| `DeskDexKit/Sources/DeskDexKit/Persistence/` | SwiftData `@Model` | CI macOS에서 값 왕복 테스트. 실제 저장·마이그레이션은 맥에서 |
| `App/` | SwiftUI 도감(홈), 검색, 명명 스와이프, 내보내기, 카드 상세(메모·수동 퇴장/복귀), 퇴장 확인 화면, 샘플 데이터 자동 시드 | CI 시뮬레이터 빌드(컴파일만). 화면 동작은 맥의 Xcode에서 [ios/README.md](../ios/README.md) 체크리스트로 |

- Xcode 프로젝트는 `ios/project.yml`(XcodeGen)로 만든다. `.xcodeproj`는 커밋하지 않는다.
- 알려진 갭: 실제 사진 로딩 없음(도감 카드 3상태도 자리표시자), 실루엣이 bbox 모양이 아님,
  도감에 장소 필터와 단기 하위 목표("이번 주 촬영 대상 N개") 없음,
  `missedCount`를 올리는 파이프라인이 없어 퇴장 확인은 샘플 카드로만 볼 수 있음,
  유령 노드를 찾았을 때의 전용 흐름(위치는 상세의 메모에 적는다)과 다음 장면에서의 매칭 없음,
  마크다운 내보내기에 사진(`assets/`) 동봉과 zip 묶음 없음(낱개 `.md` 공유),
  표본을 만드는 개별 촬영 흐름 없음(생기면 `Node.captured(specimen:)`을 거쳐야 장면 bbox가 남는다). 세부는 [ios/README.md](../ios/README.md).

## 5. 개발 환경

- 주 작업 기기는 Windows(Swift 툴체인·Xcode 없음). 맥에서만 되는 일은 [AGENTS.md](../AGENTS.md) §4.
- Python 3.13, `google-genai`, `pillow`, `python-dotenv`.
- CI: GitHub Actions `.github/workflows/ci.yml` — `checks`(ubuntu: `tools/dod.sh`. 러너에 Swift가 있어 `swift test`도 돈다. `Persistence/`는 `#if canImport(SwiftData)`로 빠진다),
  `ios`(macos: `swift test`, XcodeGen → 시뮬레이터 빌드). 공개 저장소라 macOS 러너도 무료.

## 6. 팀 운영

- PM·오케스트레이터는 Orca 봇 `DeskDex-bot`, 소통은 Slack `#deskdex`. 개발 워커는 작업마다 Orca 워크트리
  (`D:/orca/workspaces/deskdex/<이름>`)에서 브랜치·PR로 일하고, CI 초록 + 오너 승인 후 머지한다. 세부는 [TEAM.md](TEAM.md).
- GitHub 라벨: `task`, `review`, `needs-mac`.
- 봇 생성·Slack 채널 연결은 오너가 Orca에서 한다. 봇 `SOUL.md` 원본은 TEAM.md §6.

## 7. 하지 않기로 한 것

재제안하지 않는다. 바꾸려면 DECISIONS.md에 새 결정을 남긴다.

- 3D 렌더링, 커머스 연동, 전수 입력 강요, 정확한 치수 측정 — [WHY.md](WHY.md) "하지 않을 것"
- 퇴장(`status='gone'`) 자동 판정 — [scene-schema §12](scene-schema.md)
- 장소별 도감 분리(도감은 사용자 단위 하나) — [design.md](design.md) "도감의 범위"

## 8. 파일 맵

| 경로 | 역할 |
|---|---|
| `AGENTS.md`, `CLAUDE.md` | 작업 규칙·문서 안내·주석 규칙·함정(CLAUDE.md는 AGENTS.md를 불러오기만) |
| `docs/TEAM.md` | 팀 구성, Slack·이슈·PR 흐름, iOS 제약, 봇 SOUL 원본 |
| `docs/CURRENT.md` | 이 문서(현재 상태, 덮어쓰기) |
| `docs/DECISIONS.md` | 결정 로그(append-only) |
| `docs/WHY.md` | 제품의 이유, 하지 않을 것, v0 성공 판정 |
| `docs/design.md` | v0 범위, 데이터 모델, 파이프라인, 화면 |
| `docs/scene-schema.md` | 장면 파싱 VLM 계약 + 관측·실측 기록 |
| `tools/parse_scene.py` | 장면 파싱 러너(Gemini). raw.json / items.csv / summary.txt |
| `tools/score.py` | 손으로 채운 items.csv에서 §9 지표 채점 |
| `tools/visualize_crops.py` | bbox 오버레이, 물건별 크롭, crop 판정용 카드 뷰어 HTML |
| `tools/scene_brief.py` | 장면 파싱 JSON → 정리 상담·견적 참고 마크다운 브리프(프로토타입) |
| `tools/docs_lint.py` | 문서 lint(CURRENT 줄 수, DECISIONS 형식, 상대 링크) |
| `tools/comment_lint.py` | 주석 lint(연속 4줄 이하, 변천사 표지 금지) |
| `tools/dod.sh` | 완료 확인을 한 번에 |
| `.github/pull_request_template.md` | PR 체크리스트(이슈, CI, 맥 확인 항목) |
| `tools/hooks/`, `.claude/settings.json` | Claude Code hook: 세션 시작 브리핑, 문서 없는 코드 커밋 차단 |
| `runs/` | 실측 결과(사진 제외) |
| `scratch/` | 실험 사진(gitignore) |
| `ios/DeskDexKit/` | Swift 패키지: 도메인 로직 + SwiftData 모델 + 테스트 |
| `ios/App/` | SwiftUI 앱. `ContentView`(루트·저장 연결), `Features/Catalog/`(도감 홈), `Features/Search/`(검색 결과·유령 노드 제안), `Features/NamingSwipe/`(명명), `Features/Export/`(그리드 PNG·마크다운), `Features/Detail/`(카드 상세), `Features/Departure/`(퇴장 확인) |
| `ios/project.yml` | XcodeGen 스펙 |
