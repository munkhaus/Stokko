#!/usr/bin/env python3
"""Modular, 100% JSON-driven comprehensive report synthesizer (zero Markdown scraping).

Reads structured JSON outputs from:
  - summary.json (tool/run_analyses.py)
  - ux_scorecard.json (tool/score_ux_audit.py, optional)
  - readiness_state.json (docs/release/readiness_state.json, optional)
  - qualitative/*.json (optional expert subagent tracks, keeping Inside-Out strictly
    separated from the firewalled External App Analyst)
Emits comprehensive_report.json and comprehensive_report.md.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any


def _load_optional_json(path: Path) -> dict[str, Any] | None:
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def build_report(
    run_dir: Path,
    readiness_path: Path | None = None,
    ux_path: Path | None = None,
    qualitative_dir: Path | None = None,
) -> dict[str, Any]:
    summary = _load_optional_json(run_dir / "summary.json") or {"overall_status": "UNKNOWN", "steps": []}
    readiness = _load_optional_json(readiness_path) if readiness_path else None
    ux = _load_optional_json(ux_path) if ux_path else None

    inside_out: list[dict[str, Any]] = []
    outside_in: dict[str, Any] | None = None
    if qualitative_dir and qualitative_dir.is_dir():
        for jf in sorted(qualitative_dir.glob("*.json")):
            data = json.loads(jf.read_text(encoding="utf-8"))
            if data.get("perspective") == "outside-in-firewalled" or jf.stem == "external_analyst":
                outside_in = data
            else:
                inside_out.append(data)

    # Deduplicate improvements from UX + qualitative tracks
    improvements: list[dict[str, Any]] = []
    seen: set[str] = set()
    if ux:
        for f in ux.get("findings", []):
            key = f"ux:{f['screen']}:{f['message']}"
            if key not in seen:
                seen.add(key)
                improvements.append(
                    {
                        "source": "ux_scorecard",
                        "priority": "P0" if f["severity"] == "S4" else ("P1" if f["severity"] == "S3" else "P2"),
                        "title": f"[{f['screen']}] {f['message']}",
                    }
                )
    for track in inside_out:
        for imp in track.get("improvements", []):
            key = str(imp.get("title", "")).lower()
            if key and key not in seen:
                seen.add(key)
                improvements.append(imp)

    verdict = "GO"
    if summary.get("overall_status") == "FAIL" or (ux and not ux.get("passed", True)):
        verdict = "ACTION_REQUIRED"
    elif summary.get("overall_status") == "WARN":
        verdict = "CONDITIONAL_GO"

    return {
        "verdict": verdict,
        "automated_summary": summary,
        "ux_scorecard": ux,
        "readiness_state": readiness,
        "qualitative_inside_out": inside_out,
        "qualitative_outside_in_firewalled": outside_in,
        "improvements": improvements,
    }


def render_markdown(rep: dict[str, Any]) -> str:
    auto = rep["automated_summary"]
    ux = rep["ux_scorecard"]
    lines = [
        f"# Comprehensive App Analysis Report — `{rep['verdict']}`",
        "",
        "## 1. Automated Verification Summary",
        f"- **Overall Status:** `{auto.get('overall_status', 'UNKNOWN')}` ({len(auto.get('steps', []))} steps)",
        "",
    ]
    for s in auto.get("steps", []):
        lines.append(f"- `[{s['status']}]` **{s['id']}** ({s.get('duration_s', 0)}s)")

    if ux:
        lines.extend(
            [
                "",
                "## 2. Headless UX Scorecard",
                f"- **Score:** `{ux['score_pct']}%` (gate `>= {ux['min_score_pct']}%`, passed=`{ux['passed']}`)",
            ]
        )

    if rep["qualitative_outside_in_firewalled"]:
        ext = rep["qualitative_outside_in_firewalled"]
        lines.extend(
            [
                "",
                "## 3. Independent External App Analyst (Firewalled Outside-In)",
                f"- **Weighted Score:** `{ext.get('weighted_score', 'N/A')}/100` — Verdict: `{ext.get('verdict', 'N/A')}`",
            ]
        )

    lines.extend(["", "## 4. Deduplicated Improvements Backlog", ""])
    if rep["improvements"]:
        for idx, imp in enumerate(rep["improvements"], start=1):
            lines.append(f"{idx}. **[{imp.get('priority', 'P2')}]** {imp.get('title', '')} *(source: {imp.get('source', 'audit')})*")
    else:
        lines.append("No open improvements.")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Synthesize comprehensive report from JSON artifacts.")
    parser.add_argument("--run-dir", required=True)
    parser.add_argument("--readiness", default="docs/release/readiness_state.json")
    parser.add_argument("--ux-scorecard", default="build/ui_audit/ux_scorecard.json")
    parser.add_argument("--qualitative-dir", default="")
    args = parser.parse_args()

    run_dir = Path(args.run_dir)
    rep = build_report(
        run_dir=run_dir,
        readiness_path=Path(args.readiness) if args.readiness else None,
        ux_path=Path(args.ux_scorecard) if args.ux_scorecard else None,
        qualitative_dir=Path(args.qualitative_dir) if args.qualitative_dir else None,
    )
    (run_dir / "comprehensive_report.json").write_text(json.dumps(rep, indent=2) + "\n", encoding="utf-8")
    (run_dir / "comprehensive_report.md").write_text(render_markdown(rep), encoding="utf-8")
    print(f"[generate_report] verdict={rep['verdict']} improvements={len(rep['improvements'])} -> {run_dir}/comprehensive_report.md")
    return 0


if __name__ == "__main__":
    sys.exit(main())
