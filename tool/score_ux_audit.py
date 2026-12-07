#!/usr/bin/env python3
"""Generic Nielsen S4-S1 UX Scorecard generator for headless UI audit reports.

Reads audit_report.json, computes weighted 0-100% UX score, deduplicates findings,
writes ux_scorecard.json & ux_scorecard.md, and enforces --min-score + 0 S4/S3 gate.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

SEVERITY_PENALTY = {"S4": 25.0, "S3": 10.0, "S2": 2.5, "S1": 0.5}
CATEGORY_SEVERITY = {
    "crash": "S4",
    "data_loss": "S4",
    "clipped_primary_cta": "S4",
    "overflow": "S3",
    "touch_target": "S3",
    "contrast": "S3",
    "overlap": "S3",
    "mid_word_wrap": "S3",
    "ahem_font": "S3",
    "rtl_mirror": "S3",
    "cls_shift": "S2",
    "spacing": "S2",
    "polish": "S1",
}


def score_audit_report(report: dict[str, Any], min_score: float = 95.0) -> dict[str, Any]:
    raw_findings = report.get("findings", [])
    seen: set[tuple[str, str, str]] = set()
    deduped: list[dict[str, Any]] = []

    for item in raw_findings:
        cat = str(item.get("category", "polish"))
        sev = str(item.get("severity") or CATEGORY_SEVERITY.get(cat, "S2")).upper()
        screen = str(item.get("screen", "unknown"))
        msg = str(item.get("message", ""))
        key = (sev, screen, msg)
        if key in seen:
            continue
        seen.add(key)
        deduped.append({"severity": sev, "category": cat, "screen": screen, "profile": item.get("profile", "default"), "message": msg})

    counts = {s: sum(1 for f in deduped if f["severity"] == s) for s in ("S4", "S3", "S2", "S1")}
    penalty = sum(SEVERITY_PENALTY.get(f["severity"], 1.0) for f in deduped)
    score = round(max(0.0, 100.0 - penalty), 1)
    passed = score >= min_score and counts["S4"] == 0 and counts["S3"] == 0

    order = {"S4": 0, "S3": 1, "S2": 2, "S1": 3}
    deduped.sort(key=lambda x: (order.get(x["severity"], 9), x["screen"], x["message"]))

    return {
        "score_pct": score,
        "min_score_pct": min_score,
        "passed": passed,
        "severity_counts": counts,
        "total_findings": len(deduped),
        "profiles_tested": report.get("profiles", []),
        "findings": deduped,
    }


def render_scorecard_md(sc: dict[str, Any]) -> str:
    c = sc["severity_counts"]
    status = "PASS" if sc["passed"] else "FAIL"
    lines = [
        f"# Headless UX Audit Scorecard — {status}",
        "",
        f"- **UX Score:** `{sc['score_pct']}%` (gate `>= {sc['min_score_pct']}%`)",
        f"- **Severities:** `S4={c['S4']}` · `S3={c['S3']}` · `S2={c['S2']}` · `S1={c['S1']}`",
        "",
    ]
    if sc["findings"]:
        lines.extend(["| Severity | Profile | Screen | Category | Issue |", "| :---: | :--- | :--- | :--- | :--- |"])
        for f in sc["findings"]:
            lines.append(f"| {f['severity']} | {f['profile']} | {f['screen']} | {f['category']} | {f['message']} |")
    else:
        lines.append("Zero findings across all tested profiles.")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Score headless UI audit_report.json.")
    parser.add_argument("report_json", help="Path to audit_report.json")
    parser.add_argument("--min-score", type=float, default=95.0)
    parser.add_argument("--out-dir", default="", help="Optional output directory for ux_scorecard.{json,md}")
    args = parser.parse_args()

    report_path = Path(args.report_json)
    report = json.loads(report_path.read_text(encoding="utf-8"))
    sc = score_audit_report(report, min_score=args.min_score)

    out_dir = Path(args.out_dir) if args.out_dir else report_path.parent
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "ux_scorecard.json").write_text(json.dumps(sc, indent=2) + "\n", encoding="utf-8")
    (out_dir / "ux_scorecard.md").write_text(render_scorecard_md(sc), encoding="utf-8")

    print(f"[score_ux_audit] {'PASS' if sc['passed'] else 'FAIL'} score={sc['score_pct']}% S4={sc['severity_counts']['S4']} S3={sc['severity_counts']['S3']}")
    return 0 if sc["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
