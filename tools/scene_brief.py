#!/usr/bin/env python3
"""장면 파싱 JSON을 AI 정리 상담·정리전문가 견적 참고용 마크다운 브리프로 바꾼다.

  python3 tools/scene_brief.py runs/<이름>/*.raw.json
  python3 tools/scene_brief.py runs/<이름>/*.raw.json --out scratch/brief.md

여러 파일은 같은 책상을 다른 각도로 찍은 것으로 본다. 사진 사이의 같은 물건은
짝짓지 않고, 개수를 합치는 대신 범위로 적는다. distinguishing_features에는
회사명 같은 각인이 섞이므로 브리프에 옮기지 않는다.
"""
import argparse, collections, json, pathlib, sys

from parse_scene import postprocess

CATEGORY = {
    "input": "입력기기", "display": "모니터", "audio": "음향기기", "cable_power": "케이블·전원",
    "writing": "필기구", "paper": "종이·서류", "book": "책", "drinkware": "컵·다기",
    "food_drink": "간식·음료", "storage": "수납·거치", "carry": "소지품·가방", "lighting": "조명",
    "plant": "식물", "decor": "장식", "device": "전자기기", "tool": "공구·도구",
    "care": "위생·건강", "textile": "천·매트", "trash": "버릴 것 후보", "unknown": "정체 불명",
}
ANGLE = {"top_down": "위에서 내려찍음", "oblique": "비스듬히 찍음", "low": "낮은 각도"}
ISSUE = {"blur": "흐림", "too_dark": "어두움", "backlit": "역광",
         "surface_cropped": "상판 잘림", "heavy_occlusion": "가림 심함"}
ZONE = {"hot": "손 바로 닿음", "warm": "팔 뻗으면 닿음", "cold": "일어나거나 치워야 닿음"}
SUPPORT = {"desk": "상판 위", "raised": "받침·다른 물건 위", "vertical": "세로 면에 기댐", "unknown": "불명"}
SEDIMENT = {"dust": "먼지", "under_stack": "다른 물건 밑에 깔림", "behind_object": "다른 물건 뒤",
            "desk_edge": "책상 가장자리", "unopened_package": "뜯지 않은 포장",
            "tangled_cable": "엉킨 케이블", "unreachable": "손이 안 닿음"}
REASON = {"too_cluttered": "너무 어수선함", "too_small": "너무 작음",
          "out_of_focus": "초점 안 맞음", "unidentifiable": "알아볼 수 없음"}
SCREEN = {"monitor": "모니터", "laptop": "노트북", "phone": "폰", "tablet": "태블릿", "tv": "TV", "other": "기타 화면"}

# docs/scene-schema.md §4의 임계값. 문서를 고치면 여기도 고친다.
MIN_LABEL, MIN_POSITION, MIN_SURFACE_RATIO, MIN_SURFACE = 0.40, 0.50, 0.35, 0.50

INTRO = """\
아래는 내 책상 사진을 AI가 읽어 만든 현황이다. 이걸 보고 **어떻게 정리하면 좋을지** 알려 줘.

- 먼저 지금 상태를 두세 문장으로 짚고, 오늘 15분 안에 할 일 3가지를 순서대로 알려 줘.
- 그다음 물건을 활동별(예: 업무, 커피, 필기)로 묶어 "손 닿는 곳 / 조금 먼 곳 / 책상 밖" 자리를 제안해 줘. 근거가 된 물건 이름을 함께 적어 줘.
- 답이 크게 달라질 만한 것만 마지막에 최대 3개 물어봐 줘. 모든 물건을 다시 적어 달라고 하지는 마.
- 새 수납용품 구매나 특정 제품·업체 추천은 빼고, 지금 있는 것으로 답해 줘.
- 크기는 재지 않았으니 치수를 추측하지 마. 버릴지는 내가 정하니 후보로만 말해 줘.
- 물건 이름과 개수는 사진에서 추정한 것이라 틀릴 수 있다. 목록에 없다고 해서 없는 물건은 아니다.

내 상황(선택, 비워 둬도 됨): """


def pct(part, whole):
    return f"{part / whole:.0%}" if whole else "—"


def cell(text):
    return " ".join(text.split()).replace("|", "\\|")


def where(b):
    """bbox 중심을 사진 기준 위치 말로 바꾼다."""
    cx, cy = (b["x0"] + b["x1"]) / 2, (b["y0"] + b["y1"]) / 2
    col = "왼쪽" if cx < 1 / 3 else "가운데" if cx < 2 / 3 else "오른쪽"
    row = "위" if cy < 1 / 3 else "중간" if cy < 2 / 3 else "아래"
    return f"{col} {row}"


def size(item):
    """물건 수. 군집에 속한 물건은 군집의 member_count에 이미 들어 있다."""
    if item["member_of"] is not None:
        return 0
    return max(1, item["member_count"]) if item["kind"] == "cluster" else 1


def tally(items, key):
    c = collections.Counter()
    for i in items:
        c[i[key]] += size(i)
    return c


def load(path, n):
    raw = json.loads(pathlib.Path(path).read_text(encoding="utf-8"))
    if raw.get("schema_version") != "scene.v1":
        raise SystemExit(f"{path}: scene.v1 장면 파싱 JSON이 아니다")
    kept, dropped = postprocess(raw)
    return {
        "name": f"사진 {n}", "raw": raw, "items": kept,
        "off_desk": [i for i, why in dropped if why == "책상 아님"],
        "count": sum(size(i) for i in kept),
        "clusters": [i for i in kept if i["kind"] == "cluster"],
        "sediment": [i for i in kept if i["sediment"]["candidate"]],
        "trash": [i for i in kept if i["category"] == "trash"],
        "uncounted": sum(r["estimated_count"] for r in raw["unparsed_regions"]),
        "zone_ok": raw["capture_quality"]["position_confidence"] >= MIN_POSITION,
    }


def total_line(scenes):
    low = max(s["count"] for s in scenes)
    high = sum(s["count"] + s["uncounted"] for s in scenes)
    if len(scenes) == 1:
        return f"약 {low}개" + (f" (세지 못한 구역까지 치면 약 {high}개)" if high > low else "")
    return (f"약 {low}~{high}개. 아래 값은 가장 많이 잡힌 사진 한 장, 위 값은 사진끼리 "
            "겹치는 물건이 없다고 치고 세지 못한 구역까지 더한 값")


def item_table(s):
    out = ["| 물건 | 분류 | 손 닿는 정도 | 놓인 방식 | 비고 |", "|---|---|---|---|---|"]
    names = {i["id"]: i["label"] for i in s["clusters"]}
    for i in s["items"]:
        note = []
        if i["kind"] == "cluster":
            note.append(f"묶음, 약 {size(i)}개" + (f", 활동: {i['activity']}" if i["activity"] else ""))
        if i["member_of"] is not None:
            note.append(f"'{names.get(i['member_of'], '묶음')}'에 포함")
        if i["label_confidence"] < MIN_LABEL:
            note.append("이름 불확실")
        zone = ZONE[i["zone"]] if s["zone_ok"] else "판단 보류"
        out.append("| " + " | ".join(cell(x) for x in (
            i["label"], CATEGORY.get(i["category"], i["category"]), zone,
            SUPPORT.get(i["support"], i["support"]), "; ".join(note))) + " |")
    return out


def overview(scenes):
    out = ["## 1. 공간 현황", "", f"- 물건 수: {total_line(scenes)}"]
    if len(scenes) > 1:
        out.append(f"- 같은 책상을 다른 각도로 찍은 사진 {len(scenes)}장이다. 같은 물건이 다른 이름으로 "
                   "두 번 나올 수 있으니 합산하지 말고 겹쳐서 읽는다")
    for s in scenes:
        cq = s["raw"]["capture_quality"]
        bundled = sum(map(size, s["clusters"]))
        out += ["", f"### {s['name']} — {ANGLE[cq['angle']]}", "",
                f"- 물건 약 {s['count']}개"
                + (f"(낱개 {s['count'] - bundled}개, 묶음 {len(s['clusters'])}개에 {bundled}개)" if bundled else "")
                + (f", 세지 못한 물건 약 {s['uncounted']}개" if s["uncounted"] else "")]
        acts = tally([c for c in s["clusters"] if c["activity"]], "activity")
        out.append("- 활동 묶음: " + (", ".join(f"{k} 약 {v}개" for k, v in acts.items())
                                  or "잡힌 것 없음(활동별 묶기는 아래 이름을 보고 판단)"))
        if s["zone_ok"]:
            zones = tally(s["items"], "zone")
            out.append("- 손 닿는 정도: " + ", ".join(f"{v} {zones[k]}개" for k, v in ZONE.items()))
        else:
            out.append("- 손 닿는 정도: 이 사진으로는 판단 보류")
        sup = tally(s["items"], "support")
        out.append("- 놓인 방식: " + (", ".join(f"{v} {sup[k]}개" for k, v in SUPPORT.items() if sup[k]) or "없음"))
        if s["off_desk"]:
            out.append("- 책상 밖이라 개수에서 뺀 것: " + ", ".join(i["label"] for i in s["off_desk"]))
        if s["items"]:
            out += ["", *item_table(s)]
    return out


def signals(scenes):
    out = ["## 2. 정리 우선순위 신호", ""]
    trash = [f"{i['label']} ({s['name']}, {where(i['bbox'])})" for s in scenes for i in s["trash"]]
    out.append("- 버릴 것 후보: " + (", ".join(trash) or "사진에서 잡힌 것 없음"))

    by_signal = collections.defaultdict(list)
    for s in scenes:
        for i in s["sediment"]:
            for sig in i["sediment"]["signals"] or ["기타"]:
                by_signal[SEDIMENT.get(sig, sig)].append(f"{i['label']} ({s['name']}, {where(i['bbox'])})")
    if by_signal:
        out.append("- 오래 손대지 않은 듯한 물건:")
        out += [f"  - {sig}: {', '.join(labels)}" for sig, labels in by_signal.items()]
    else:
        out.append("- 오래 손대지 않은 듯한 물건: 사진에서 신호 없음(안 쓰는 물건이 없다는 뜻은 아님)")

    regions = [(s, r) for s in scenes for r in s["raw"]["unparsed_regions"]]
    if regions:
        out.append("- 뒤섞이거나 안 보여서 세지 못한 구역:")
        out += [f"  - {s['name']}, {where(r['bbox'])}: 약 {r['estimated_count']}개, {REASON[r['reason']]}"
                for s, r in regions]
    else:
        out.append("- 뒤섞이거나 안 보여서 세지 못한 구역: 없음")

    for s in scenes:
        # 모니터는 원래 손이 안 닿는 자리에 두는 물건이라 정리 신호가 아니다.
        cold = [i["label"] for i in s["items"]
                if s["zone_ok"] and i["zone"] == "cold" and i["category"] != "display"]
        if cold:
            out.append(f"- 손이 잘 안 닿는 자리의 물건({s['name']}): {', '.join(cold)}")
    return out


def estimate(scenes):
    head = [s["name"] for s in scenes]
    counts = [tally(s["items"], "category") for s in scenes]
    cats = sorted({k for c in counts for k in c if c[k]}, key=lambda k: (-max(c[k] for c in counts), CATEGORY.get(k, k)))
    rows = [("분류", *head), ("---", *["---:"] * len(head))]
    rows += [(CATEGORY.get(k, k), *[str(c[k]) for c in counts]) for k in cats]
    rows += [
        ("**센 물건 합계**", *[f"**{s['count']}**" for s in scenes]),
        ("묶음 수", *[str(len(s["clusters"])) for s in scenes]),
        ("세지 못한 물건(추정)", *[str(s["uncounted"]) for s in scenes]),
        ("혼잡 비중(세지 못한 물건 ÷ 전체)", *[pct(s["uncounted"], s["count"] + s["uncounted"]) for s in scenes]),
        ("침전 비중(오래 손대지 않은 듯한 물건 ÷ 센 물건)",
         *[pct(sum(map(size, s["sediment"])), s["count"]) if s["sediment"] else "신호 없음" for s in scenes]),
    ]
    out = ["## 3. 정리전문가 견적 참고", "", f"- 전체 물량: {total_line(scenes)}", "",
           *["| " + " | ".join(r) + " |" for r in rows], "", "**사진을 함께 보낼 때 가릴 곳**", ""]
    for s in scenes:
        regions = [f"{SCREEN[r['kind']]} 화면(사진 {where(r['bbox'])})" for r in s["raw"]["screen_regions"]]
        out.append(f"- {s['name']}: " + (", ".join(regions) or "잡힌 화면 없음"))
    out += ["- 회사명·이름이 적힌 라벨, 서류 글자, 사람은 자동으로 찾지 않았다. 보내기 전에 직접 확인한다",
            "", "**이 자료의 한계**", "",
            "- 치수 미측정: 가구와 물건의 크기, 수납 용량은 이 자료로 알 수 없다"]
    out.append("- 단일 각도 기준: " + ("사진 한 장에서 보이는 것만 셌다" if len(scenes) == 1 else
                                 "사진마다 그 각도에서 보이는 것만 셌고, 사진 사이의 같은 물건은 짝짓지 않았다"))
    out.append("- 책상 위만 본 것이다. 서랍 안, 책상 아래, 방 전체 물량은 들어 있지 않다")
    for s in scenes:
        cq = s["raw"]["capture_quality"]
        notes = [ISSUE[i] for i in cq["issues"]]
        if cq["surface_ratio"] < MIN_SURFACE_RATIO:
            notes.append("상판이 작게 찍힘")
        if s["raw"]["surface"]["confidence"] < MIN_SURFACE:
            notes.append("상판 위치가 불확실해 재촬영 권장")
        out.append(f"- {s['name']} 촬영 상태: {ANGLE[cq['angle']]}, 상판이 사진의 약 {cq['surface_ratio']:.0%}, "
                   + (", ".join(notes) or "품질 문제 표시 없음"))
    return out


def brief(scenes):
    parts = [["# 책상 정리 상담 브리프", "", INTRO.rstrip()], overview(scenes), signals(scenes), estimate(scenes)]
    return "\n\n".join("\n".join(p) for p in parts) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("scenes", nargs="+", help="parse_scene.py가 만든 *.raw.json (여러 개면 같은 책상)")
    ap.add_argument("--out", help="저장할 .md 경로. 없으면 표준 출력")
    args = ap.parse_args()

    text = brief([load(p, n) for n, p in enumerate(args.scenes, 1)])
    if args.out:
        pathlib.Path(args.out).write_text(text, encoding="utf-8")
    else:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stdout.write(text)


if __name__ == "__main__":
    main()
