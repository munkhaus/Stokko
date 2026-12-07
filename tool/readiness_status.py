#!/usr/bin/env python3
"""JSON-backed release readiness convergence calculator (replaces Markdown scraping).

Exit codes:
  0 = TARGET_MET (solvable readiness >= threshold and 0 open solvable P0)
  1 = CONTINUE (agent-solvable work remains)
  2 = BLOCKED_EXTERNAL (only manual-only / external items remain)
  3 = MAX_RETRIES_EXCEEDED
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any


def evaluate_state(state: dict[str, Any], retry: int, max_retries: int, threshold: float) -> dict[str, Any]:
    dimensions = state.get("dimensions", [])
    issues = state.get("issues", [])

    solvable_scores = [d["score"] for d in dimensions if not d.get("manual_only", False)]
    all_scores = [d["score"] for d in dimensions]
    solvable_pct = round((sum(solvable_scores) / (len(solvable_scores) * 10.0)) * 100.0, 1) if solvable_scores else 0.0
    overall_pct = round((sum(all_scores) / (len(all_scores) * 10.0)) * 100.0, 1) if all_scores else 0.0

    open_issues = [i for i in issues if i.get("status", "open") == "open"]
    solvable_open = [i for i in open_issues if not i.get("manual_only", False)]
    manual_open = [i for i in open_issues if i.get("manual_only", False)]
    solvable_p0 = [i for i in solvable_open if i.get("priority") == "P0"]

    if solvable_pct >= threshold and len(solvable_p0) == 0 and len(solvable_open) == 0:
        code, verdict = (2, "BLOCKED_EXTERNAL") if manual_open else (0, "TARGET_MET")
    elif solvable_pct >= threshold and len(solvable_p0) == 0 and not solvable_open:
        code, verdict = 0, "TARGET_MET"
    elif retry >= max_retries:
        code, verdict = 3, "MAX_RETRIES_EXCEEDED"
    else:
        code, verdict = 1, "CONTINUE"

    return {
        "verdict": verdict,
        "exit_code": code,
        "solvable_readiness_pct": solvable_pct,
        "overall_readiness_pct": overall_pct,
        "threshold_pct": threshold,
        "open_solvable_p0": len(solvable_p0),
        "open_solvable_total": len(solvable_open),
        "open_manual_only_total": len(manual_open),
        "retry": retry,
        "max_retries": max_retries,
    }


def render_markdown(state: dict[str, Any], summary: dict[str, Any]) -> str:
    lines = [
        f"# Release Readiness Report — {state.get('app_name', 'App')}",
        "",
        f"- **Verdict:** `{summary['verdict']}`",
        f"- **Agent-Solvable Readiness:** `{summary['solvable_readiness_pct']}%` (target `>= {summary['threshold_pct']}%`)",
        f"- **Overall Readiness:** `{summary['overall_readiness_pct']}%`",
        f"- **Open Solvable P0:** `{summary['open_solvable_p0']}` · **Open Solvable Total:** `{summary['open_solvable_total']}` · **Manual-Only:** `{summary['open_manual_only_total']}`",
        "",
        "## Dimensions",
        "",
        "| Dimension | Score (/10) | Scope | Notes |",
        "| :--- | :---: | :---: | :--- |",
    ]
    for d in state.get("dimensions", []):
        scope = "manual-only" if d.get("manual_only") else "agent-solvable"
        lines.append(f"| {d['name']} | {d['score']} | {scope} | {d.get('notes', '')} |")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Evaluate structured release readiness state.")
    parser.add_argument("--state", default="docs/release/readiness_state.json")
    parser.add_argument("--render-md", default="")
    parser.add_argument("--retry", type=int, default=0)
    parser.add_argument("--max-retries", type=int, default=5)
    parser.add_argument("--threshold", type=float, default=95.0)
    parser.add_argument("--no-exit-code", action="store_true")
    args = parser.parse_args()

    state = json.loads(Path(args.state).read_text(encoding="utf-8"))
    summary = evaluate_state(state, args.retry, args.max_retries, args.threshold)

    if args.render_md:
        out = Path(args.render_md)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(render_markdown(state, summary), encoding="utf-8")

    print(json.dumps(summary, indent=2))
    return 0 if args.no_exit_code else summary["exit_code"]


if __name__ == "__main__":
    sys.exit(main())
