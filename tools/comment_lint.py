#!/usr/bin/env python3
"""주석 lint — AGENTS.md §3 "주석 규칙" 중 기계로 확인할 수 있는 것.

  python3 tools/comment_lint.py

- 주석에 변천사 표지(날짜, "이 환경에서 확인 못 했다", "원래 ~로 짰다" 등)가 없다
- 연속 주석은 4줄 이하, Python docstring은 15줄 이하
"""
import pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAX_BLOCK, MAX_DOCSTRING = 4, 15
HISTORY = re.compile(
    r"\b20\d\d-\d\d(-\d\d)?\b|이 환경|확인할 수 없었|확인 못 했|확인하지 못|미검증|컴파일해보지|컴파일된 적"
    r"|원래 .*짰|첫 실행|사용자가 .*(성공|요청)|이번 PR|예전에는"
)
LINE_COMMENT = {".swift": "//", ".mjs": "//", ".py": "#"}

files = subprocess.run(["git", "-C", str(ROOT), "ls-files", "*.swift", "tools/*.py", "tools/hooks/*.mjs"],
                       capture_output=True, text=True, check=True).stdout.split()
errors = []
for rel in files:
    path = ROOT / rel
    if not path.exists() or path.resolve() == pathlib.Path(__file__).resolve():
        continue
    mark = LINE_COMMENT[path.suffix]
    lines = path.read_text(encoding="utf-8").splitlines()
    run, str_start, is_doc = 0, None, False
    for i, line in enumerate(lines, 1):
        s = line.strip()
        is_comment = str_start is None and s.startswith(mark) and not s.startswith("#!") \
            and "swift-tools-version" not in s and not s.startswith("// MARK:")
        if path.suffix == ".py" and s.count('"""') == 1:
            if str_start is None:
                str_start, is_doc = i, s.startswith('"""')
            else:
                if is_doc and i - str_start + 1 > MAX_DOCSTRING:
                    errors.append(f"{rel}:{str_start}: docstring {i - str_start + 1}줄(최대 {MAX_DOCSTRING})")
                str_start = None
        in_doc = str_start is not None and is_doc
        text = s[len(mark):] if is_comment else (s if in_doc else "")
        if text and HISTORY.search(text):
            errors.append(f"{rel}:{i}: 변천사로 보이는 주석 — DECISIONS.md·커밋 메시지로 옮긴다: {s[:80]}")
        run = run + 1 if is_comment else 0
        if run == MAX_BLOCK + 1:
            errors.append(f"{rel}:{i - MAX_BLOCK}: 연속 주석이 {MAX_BLOCK}줄을 넘는다 — 설명은 문서로, 코드엔 이유 한두 줄만")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print(f"comment lint OK ({len(files)}개 파일)")
