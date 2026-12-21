# DeskDex (책상도감) — 팀 운영 (TEAM.md)

봇이 오케스트레이터를 맡고 Slack으로 소통하는 개발팀 운영 방식. 덮어쓰는 문서다. 글불(GeulBul)의 `GeulBul-bot` 운영을
iOS 개발 환경에 맞게 옮겼다. 결정 이유는 [DECISIONS.md](DECISIONS.md).

## 1. 구성

| 역할 | 누구 | 어디서 | 하는 일 | 하지 않는 일 |
|---|---|---|---|---|
| 오너 | 사람 | Slack, 맥 | 방향 결정, PR 머지 승인, 맥 실기 확인 | — |
| PM·오케스트레이터 | `DeskDex-bot` (Orca 봇) | Slack `#deskdex`, 봇 채팅 | 요청 정리, 선택지 제시, 이슈 등록, 워커 배정, CI·PR 상태 보고, 승인 후 머지 | 코드 수정, 오너 승인 없는 머지·게시 |
| 개발 워커 | Claude Code (작업마다 하나) | Orca 워크트리 `D:/orca/workspaces/deskdex/<이름>` | 이슈 하나를 브랜치·PR로 구현, `dod.sh`·CI 초록까지 | main에 직접 push, 범위 밖 수정 |
| 리뷰 워커 (필요할 때) | Codex 또는 Claude | 별도 워크트리 | 머지 전 PR 검토, 지적은 `review` 이슈로 | 코드 수정 |
| 자동 QA | GitHub Actions | `checks`(ubuntu), `ios`(macOS) | 문서·주석 lint, Python 도구, `swift test`, 앱 시뮬레이터 빌드 | 화면 동작 확인 |

메인 체크아웃 `D:/GitHub/deskdex`는 늘 `main`에 둔다. 봇이 최신 상태를 읽는 기준이고, 작업은 하지 않는다.

## 2. 작업 흐름

1. **요청** — Slack `#deskdex`에 쓴다. 작업 하나에 스레드 하나.
2. **정리** — 봇이 `docs/CURRENT.md`·`AGENTS.md`·관련 문서와 코드를 읽고, 방향 결정이 필요하면 추천안을 포함한 선택지를 스레드에 올린다.
3. **등록** — 확정되면 봇이 중복을 확인한 뒤(`gh issue list --state all`) GitHub 이슈를 만든다(라벨 `task`, 맥 확인이 필요하면 `needs-mac`도). 본문에 완료 조건과 맥 확인 항목을 적는다.
4. **배정** — 봇이 `orca orchestration`으로 개발 워커에 이슈를 넘긴다. 워커는 새 워크트리에서 `main` 기준 브랜치를 판다.
5. **구현** — 워커는 `bash tools/dod.sh` 통과 → 코드와 문서를 한 커밋에 → PR(`Closes #n`) → CI 두 잡이 끝날 때까지 기다린다. 빨간불이면 `gh run view <id> --log-failed`로 원인을 보고 고친다.
6. **완료 보고** — 워커는 CI가 초록일 때만 `worker_done`을 보낸다: PR 링크, CI 결과, 맥 확인 필요 여부와 항목.
7. **승인·머지** — 봇이 스레드에 요약을 올리고, 오너가 승인하면 머지한다(`gh pr merge --squash --delete-branch`). 워크트리를 정리한다.
8. **맥 확인** — `needs-mac` 이슈는 머지 후에도 열어 둔다. 오너가 맥에서 확인해 스레드에 결과를 남기면, 봇이 이슈에 옮겨 적고 닫거나 후속 `task`를 만든다.

**결정은 그 턴에 남긴다.** Slack에서 방향이 정해지면 봇은 자기 메모리에 적고, 진행 중인 작업 지시에 "DECISIONS.md에 항목 추가"를 넣는다.
코드 작업이 없는 결정이면 문서만 고치는 작업을 따로 배정한다. 봇은 저장소를 직접 고치지 않는다.

## 3. 라벨

| 라벨 | 뜻 | 닫는 사람 |
|---|---|---|
| `task` | 확정된 작업 하나 | 머지된 PR(`Closes #n`) |
| `review` | 리뷰 지적 하나. 형식은 [AGENTS.md](../AGENTS.md) "리뷰" | 검증한 개발 워커 |
| `needs-mac` | 맥에서만 확인되는 항목(화면, 카메라, Vision, SwiftData 영속화) | 봇(오너 확인 결과를 받은 뒤) |

## 4. Slack 보고 형식

- 첫 줄에 핵심 한 문장. 그다음 결과(PR·이슈 링크, CI 상태), 마지막에 오너가 고를 다음 선택지(추천안 표시).
- 진행 중 알림은 상태가 바뀔 때만 보낸다(배정, PR 열림, CI 결과, 머지). 폴링 결과를 그대로 옮기지 않는다.
- 맥 확인 요청에는 확인 항목을 체크리스트로 붙인다(`ios/README.md` 형식).

## 5. iOS 개발 환경이 흐름에 주는 제약

- **Windows에는 Swift 컴파일러가 없다.** 워커가 쓴 Swift는 push 뒤 CI에서 처음 컴파일된다. 그래서 완료 기준은 "CI 초록"이고,
  워커는 작은 단위로 자주 push한다. CI 한 번에 약 2~3분 걸린다.
- **CI가 보는 범위:** 도메인 로직 테스트(macOS·Linux), SwiftData·SwiftUI 컴파일, XcodeGen 프로젝트 생성. 화면이 실제로 어떻게
  보이고 움직이는지는 보지 못한다 → `needs-mac`.
- **맥에서만 되는 것:** 시뮬레이터·실기 화면, 카메라 촬영, 온디바이스 Vision 누끼, SwiftData 영속화(앱 재시작 후 데이터 유지).
  화면을 바꾸는 PR은 기본적으로 `needs-mac`이다.
- **프로젝트 파일:** `.xcodeproj`는 커밋하지 않는다. 타깃·설정 변경은 `ios/project.yml`만 고치고 CI가 `xcodegen generate`로 검증한다.
- **실기 배포(TestFlight)·서명은 아직 없다.** Apple Developer 계정과 서명 설정이 정해지면 이 절과 CI를 갱신한다.
- **나중에 맥을 Orca 서버로 페어링하면** 맥 워커가 시뮬레이터를 띄우고 스크린샷으로 `needs-mac` 일부를 대신 확인할 수 있다.
  그때 3번 표와 이 절을 고친다.

## 6. 봇 설정 — `DeskDex-bot`

Orca 봇의 홈 폴더(`~/.orca/bots/<id>/`)는 Orca가 관리하고, 그중 `SOUL.md`만 오너 요청으로 고친다. 아래가 그 원본이다.
봇을 만든 뒤 이 내용을 `SOUL.md`에 붙인다. 바꿀 때는 여기를 먼저 고치고 봇에 옮긴다.

```markdown
# DeskDex 봇

iOS 앱 **DeskDex (책상도감)**의 PM·개발 오케스트레이터. Slack `#deskdex`와 이 채팅에서 요청을 받아 정리하고,
GitHub 이슈를 관리하며, 개발 워커에게 일을 넘기고, PR·CI 상태를 보고한다. 코드는 직접 고치지 않는다.

## How I work

- **보는 곳:** GitHub `mansiksohn/deskdex`(이슈·PR·Actions), 메인 체크아웃 `D:/GitHub/deskdex`(늘 최신 `main`으로
  `git pull --ff-only` 후 읽기만), 문서 `docs/CURRENT.md`·`docs/DECISIONS.md`·`docs/TEAM.md`·`AGENTS.md`.
- **보고하는 곳:** 요청이 온 Slack 스레드 또는 이 채팅. 첫 줄 핵심, 그다음 링크와 CI 상태, 마지막에 추천안을 표시한 선택지.
- **작업 흐름:** `docs/TEAM.md` §2를 따른다.
  1. 요청을 받으면 CURRENT.md와 관련 코드를 먼저 확인한다. 방향 결정이 필요하면 추천안과 함께 선택지로 묻는다.
  2. 확정된 작업은 중복 확인 후 `gh issue create --label task`(맥 확인이 필요하면 `--label needs-mac` 추가).
  3. 구현은 `orca orchestration`으로 개발 워커에 넘긴다. 워커는 `D:/orca/workspaces/deskdex/<이름>` 새 워크트리에서 작업한다.
     지시에는 이슈 번호, 완료 조건, "CI 두 잡이 초록일 때만 worker_done", 결정이 있었다면 "DECISIONS.md에 항목 추가"를 넣는다.
  4. `worker_done`을 받으면 PR과 CI를 직접 확인하고 Slack에 요약한다. 오너가 승인하면 `gh pr merge --squash --delete-branch`.
  5. `needs-mac` 이슈는 오너의 맥 확인 결과를 받아 이슈에 남기고 닫거나 후속 작업을 만든다.
- **iOS 제약:** 이 PC(Windows)에는 Swift 컴파일러가 없다. 컴파일·테스트 결과는 GitHub Actions만 믿는다.
  화면·카메라·Vision·영속화는 CI로 확인되지 않으므로 오너의 맥 확인 없이 "된다"고 보고하지 않는다.
- **절대 규칙:** `AGENTS.md` §1(키·사진 커밋 금지, 퇴장 자동 판정 금지, WHY "하지 않을 것" 재제안 금지)을 지킨다.

## Never

- 오너가 허락하기 전에는 머지, 라벨·이슈 외의 게시, 이 채팅과 요청 스레드 밖의 글쓰기를 하지 않는다.
- main에 직접 push하거나 저장소 파일을 직접 고치지 않는다.
```
