# DeskDex (책상도감) — 작업 규칙 (AGENTS.md)

모든 에이전트(Claude Code, Codex, Orca 봇 등) 공통 규칙·문서 안내·함정. Claude Code는 `CLAUDE.md`가 이 파일을 불러온다.

## 문서 안내 — 필요한 것만 연다

| 알고 싶은 것 | 문서 | 읽는 법 |
|---|---|---|
| 지금 무엇이 되어 있고 무엇이 남았나(단계, 검증 상태, 파일 맵) | [docs/CURRENT.md](docs/CURRENT.md) | 작업 시작 시 |
| 누가 무엇을 하나, Slack·이슈·PR 흐름, iOS 제약 | [docs/TEAM.md](docs/TEAM.md) | 봇이거나 봇에게서 작업을 받았을 때 |
| 결정과 그 이유 | [docs/DECISIONS.md](docs/DECISIONS.md) | grep으로 찾는다. 덧붙일 때는 끝부분만 읽는다 |
| 왜 이 제품인가, 하지 않을 것, v0 성공 판정 | [docs/WHY.md](docs/WHY.md) | 제품 방향 질문일 때만 |
| v0 범위, 데이터 모델, 화면 설계 | [docs/design.md](docs/design.md) | 데이터 모델·화면 작업일 때 |
| 장면 파싱 VLM 계약(스키마·프롬프트·합격선·실측) | [docs/scene-schema.md](docs/scene-schema.md) | 파싱 작업일 때. 길어서 `grep -n '^## '`로 절을 찾아 범위만 읽는다 |
| iOS 빌드 방법·맥 확인 체크리스트 | [ios/README.md](ios/README.md) | iOS 작업일 때 |

**믿는 순서:** 코드 > CURRENT.md > DECISIONS.md > design.md·scene-schema.md > WHY.md. 기억이나 예전 대화와 CURRENT.md가 다르면 CURRENT.md가 맞다.
이미 내린 결정을 바꾸자고 할 때는 DECISIONS.md의 그 항목 이유를 짚고 반박한다.

## 1. 절대 규칙

- **비밀:** API 키는 루트 `.env`에만 둔다(gitignore 대상). 커밋·로그·`runs/` 산출물에 키를 남기지 않는다.
- **사진:** 실험 사진은 `scratch/`(gitignore)에 둔다. 사진에는 자산 라벨·사람이 찍힌다([scene-schema §14](docs/scene-schema.md)). 원본 사진은 커밋하지 않는다. `runs/`의 JSON·CSV 결과만 커밋한다.
- **퇴장은 사용자가 누른다:** 파이프라인은 `status='gone'`을 자동으로 부여하지 않는다. 한 장면의 미검출은 부재의 증거가 아니다([scene-schema §12](docs/scene-schema.md)).
- **WHY의 "하지 않을 것"은 재제안하지 않는다**(3D 렌더링, 커머스 연동, 전수 입력 강요, 치수 측정). 바꾸려면 DECISIONS.md에 새 결정을 남긴다.
- **main에 직접 push하지 않는다.** 작업은 브랜치 → PR → CI 초록 → 오너 승인 후 머지([TEAM.md](docs/TEAM.md) §2).

## 2. 검증

```
bash tools/dod.sh
```

Python 도구 문법, 문서 lint(`tools/docs_lint.py`), 주석 lint(`tools/comment_lint.py`), 채점기 실행(`score.py`), `swift test`를 한 번에 돌린다.
Swift가 없는 환경(Windows)에서는 `swift test`를 건너뛴다고 표시한다. 성공한 단계는 한 줄만, 실패한 단계만 출력이 나온다. 작업을 끝내기 전에 반드시 통과시킨다.

**Swift를 고쳤으면 push 후 CI 두 잡(`checks`, `ios`)이 초록인지까지 확인해야 끝난다.** Windows에서는 CI가 유일한 컴파일러다.
`gh pr checks <PR> --watch`로 기다리고, 실패하면 `gh run view <run-id> --log-failed`로 본다. 화면 동작은 CI로 확인되지 않는다 → 맥 확인 항목을 PR에 적는다.

## 3. 작업 종료 규칙

사용자가 문서 갱신을 따로 요청하지 않아도 매 작업의 일부로 한다.

1. 바뀐 사실은 `docs/CURRENT.md`에 덮어써서 반영한다(300줄 이하, 넘치면 세부는 다른 문서 링크로).
2. 결정이 있었으면 `docs/DECISIONS.md` 맨 아래에 템플릿대로 한 항목을 추가한다(append-only). 검증 로그는 커밋 메시지에 쓴다.
3. 데이터 모델·화면 설계가 바뀌면 `docs/design.md`, 파싱 계약(스키마·프롬프트·합격선)이 바뀌면 `docs/scene-schema.md`를 고친다. 합격선을 바꾸면 `tools/score.py`의 `GATES`도 같이 고친다.
4. 코드와 문서를 한 커밋에 넣는다.

- **결정은 내려진 그 턴에 기록한다.** 사용자가 방향을 정하면("~로 단순화", "~는 빼자", "~로 확정") 코드 변경이 없어도 그 턴에 DECISIONS.md 항목을 쓴다. 미루면 다른 세션은 그 결정을 모른다.
- **기계로 확인할 수 있는 규칙은 테스트·lint로 옮긴다.** 아래 함정 중 막을 수 있는 것은 승격하고 여기서 지운다.
- **자동 장치(`.claude/settings.json`):** 세션 시작 hook(`tools/hooks/session_brief.mjs`)이 뒤처짐과 main에 안 들어간 다른 브랜치를 알려 준다. 커밋 hook(`tools/hooks/commit_docs_guard.mjs`)은 코드만 바뀌고 CURRENT·DECISIONS·design·scene-schema·TEAM·AGENTS가 그대로인 커밋을 막는다(문서에 남길 게 없으면 커밋 메시지에 `[docs-skip]`). 같은 명령 안에서 문서를 고치고 바로 커밋하면 hook이 문서 변경을 못 본다 — 문서 수정과 커밋은 따로 실행한다.

## 4. 주석 규칙

코드에는 **지금 이 코드가 왜 이렇게 되어 있는지**만 남긴다. 나머지는 자리가 정해져 있다.

| 쓰고 싶은 것 | 둘 곳 |
|---|---|
| 왜 이 방식을 골랐나, 버린 대안 | DECISIONS.md |
| 언제·누가·어떤 시행착오로 바뀌었나, 검증 결과 | 커밋 메시지, PR 본문 |
| 아직 안 된 것, 알려진 갭 | CURRENT.md, 또는 `task` 이슈 |
| 스키마·설계 설명 | design.md, scene-schema.md (코드에는 절 이름만 짧게) |

- 주석 한 덩어리는 4줄 이하, 대부분은 한 줄. 문서 내용을 다시 풀어 쓰지 않는다.
- 날짜, "이 환경에서 확인 못 했다", "원래 ~로 짰다", "첫 실행", "미검증" 같은 변천사 표지는 쓰지 않는다.
- 이름과 타입으로 드러나는 것은 주석으로 반복하지 않는다. `TODO`는 `TODO(#이슈번호)` 형식으로만.
- `tools/comment_lint.py`가 앞의 두 규칙(길이, 변천사 표지)을 검사한다.

## 5. 리뷰 — GitHub 이슈로 주고받는다

- **리뷰하는 에이전트:** 지적 하나당 이슈 하나, 라벨 `review`. 본문은 문서/의도(파일:줄), 코드가 실제로 하는 일(파일:줄), 결과, 개선 제안.
  파일:줄은 최신 `origin/main` 기준. 올리기 전에 `gh issue list --label review --state all`로 중복을 확인한다. 코드는 고치지 않는다.
- **작업하는 에이전트:** 열린 `review` 이슈를 하나씩 검증한다. 맞으면 고치고 커밋 메시지에 `(#번호)`를 달아 닫는다.
  틀렸거나 보류면 이유를 댓글로 남기고 닫는다. 결정이 생기면 이슈가 아니라 DECISIONS.md에 기록한다.

## 6. 어디서 무엇을 하나 (Windows ↔ 맥)

| 작업 | Windows | 맥 |
|---|---|---|
| 문서, 장면 파싱 도구(`tools/*.py`), 실측 | 된다 | 된다 |
| `DeskDexKit`·`App` Swift 코드 작성 | 된다(컴파일은 CI가) | 된다 |
| `swift test`, 앱 컴파일 | CI로만 | 로컬에서 바로 |
| 시뮬레이터·실기 화면, 카메라, 온디바이스 Vision(누끼), SwiftData 영속화 | 안 된다 → `needs-mac` | 된다 |

## 7. 작업 재개 체크리스트 (오래 쉬었다가, 또는 다른 세션의 PR이 머지된 뒤)

1. `git status`가 깨끗한지 본 뒤 `git fetch origin && git merge --ff-only origin/main`.
2. Claude 세션을 새로 시작한다(`CLAUDE.md`·`AGENTS.md`·hook은 세션 시작 때만 읽힌다).
3. 세션 시작 브리핑의 경고(뒤처짐, 미병합 브랜치)를 먼저 처리한다. 합칠지 버릴지는 사용자에게 묻는다.
4. `bash tools/dod.sh`로 기준선이 초록인지 확인하고 시작한다.

## 8. 함정 (Pitfalls)

- 스키마와 프롬프트의 원본은 `docs/scene-schema.md`의 첫 ```` ```json ```` 블록과 첫 ```` ```text ```` 블록이다. `parse_scene.py`가 그대로 읽으므로 코드에 사본을 만들지 않는다. 문서에서 그 두 블록보다 앞에 다른 json/text 블록을 넣으면 파서가 엉뚱한 것을 읽는다.
- 사진은 EXIF orientation을 픽셀에 적용한 뒤 써야 한다(`ImageOps.exif_transpose`). 안 하면 bbox 좌표와 zone이 통째로 틀어진다([scene-schema §5](docs/scene-schema.md)).
- 모니터 bbox는 자기 화면 영역과 겹친다 → 화면 영역 필터가 모니터 자체를 버린 적이 있다([scene-schema §16](docs/scene-schema.md)).
- Gemini `response_json_schema`는 `const`를 지원하지 않는다 → `to_gemini_schema`가 `enum` 하나짜리로 바꾼다. 스키마에 새 키워드를 쓰면 지원 목록(그 함수 docstring)부터 확인한다.
- Windows 콘솔에서 `score.py` 등의 한글 출력이 깨지면 `PYTHONIOENCODING=utf-8`을 준다(`dod.sh`는 이미 준다).
- SwiftData·SwiftUI는 Linux의 Swift로 컴파일되지 않는다. 도메인 로직(`DeskDexKit/Sources/DeskDexKit/Domain/`)은 Foundation만 쓰고, SwiftData 코드는 `#if canImport(SwiftData)`로 감싼다(CI `checks` 잡이 Linux에서 `swift test`를 돈다).
- `DeskDexKit`의 `Scene`(촬영 장면)은 SwiftUI의 `Scene`과 이름이 같다. `import SwiftUI`와 `import DeskDexKit`을 함께 쓰는 파일에서는 `SwiftUI.Scene` / `DeskDexKit.Scene`으로 적는다(안 그러면 'Scene' is ambiguous로 앱 빌드가 실패한다).
- 앱 타깃에 새 Swift 파일을 넣을 때는 `ios/App/` 아래에 두기만 하면 된다(`project.yml`이 폴더째 포함). `.xcodeproj`는 생성물이라 커밋하지 않는다.
