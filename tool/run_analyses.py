#!/usr/bin/env python3
"""Manifest-driven parallel analysis runner for Consumer App Factory.

Reads tool/analyses_manifest.json directly (zero duplicated step lists), executes
parallel groups with isolated logs, emits summary.json, and supports baseline diffs.
Exit codes: 0 = PASS, 20 = WARN (skipped/non-blocking), 1 = FAIL.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import subprocess
import sys
import time
from pathlib import Path
from typing import Any


def _run_step(step: dict[str, Any], repo_root: Path, logs_dir: Path, dry_run: bool) -> dict[str, Any]:
    step_id = step["id"]
    req_file = step.get("requires_file")
    req_dir = step.get("requires_dir")

    if req_file and not (repo_root / req_file).exists():
        return {"id": step_id, "name": step["name"], "status": "SKIP", "reason": f"missing {req_file}", "duration_s": 0.0}
    if req_dir and not (repo_root / req_dir).is_dir():
        return {"id": step_id, "name": step["name"], "status": "SKIP", "reason": f"missing {req_dir}", "duration_s": 0.0}

    cmd = step["command"]
    if dry_run:
        return {"id": step_id, "name": step["name"], "status": "DRY_RUN", "command": cmd, "duration_s": 0.0}

    start = time.monotonic()
    log_path = logs_dir / f"{step_id}.log"
    try:
        proc = subprocess.run(
            cmd,
            cwd=repo_root,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            check=False,
        )
        duration = round(time.monotonic() - start, 2)
        log_path.write_text(proc.stdout or "", encoding="utf-8")
        status = "PASS" if proc.returncode == 0 else ("WARN" if proc.returncode == 20 else "FAIL")
        return {
            "id": step_id,
            "name": step["name"],
            "status": status,
            "exit_code": proc.returncode,
            "duration_s": duration,
            "log": str(log_path),
        }
    except FileNotFoundError as exc:
        duration = round(time.monotonic() - start, 2)
        log_path.write_text(str(exc), encoding="utf-8")
        return {
            "id": step_id,
            "name": step["name"],
            "status": "WARN",
            "exit_code": 127,
            "reason": f"tool unavailable: {cmd[0]}",
            "duration_s": duration,
            "log": str(log_path),
        }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run manifest-driven analyses.")
    parser.add_argument("--manifest", default="tool/analyses_manifest.json")
    parser.add_argument("--profile", choices=["fast", "standard", "full"], default="fast")
    parser.add_argument("--only", default="", help="Comma-separated step IDs to run")
    parser.add_argument("--out", default="build/analyses/latest")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--compare", default="", help="Optional previous summary.json for delta")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    manifest = json.loads((repo_root / args.manifest).read_text(encoding="utf-8"))
    only_ids = {s.strip() for s in args.only.split(",") if s.strip()}

    selected = [
        s
        for s in manifest["automated_steps"]
        if args.profile in s.get("profiles", []) and (not only_ids or s["id"] in only_ids)
    ]

    out_dir = repo_root / args.out
    logs_dir = out_dir / "logs"
    logs_dir.mkdir(parents=True, exist_ok=True)

    # Preserve manifest group order while running steps inside each group concurrently
    group_order: list[str] = []
    groups: dict[str, list[dict[str, Any]]] = {}
    for step in selected:
        grp = step.get("parallel_group", "default")
        if grp not in groups:
            group_order.append(grp)
            groups[grp] = []
        groups[grp].append(step)

    results: list[dict[str, Any]] = []
    for grp in group_order:
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            futs = [pool.submit(_run_step, s, repo_root, logs_dir, args.dry_run) for s in groups[grp]]
            for fut in futs:
                results.append(fut.result())

    overall = "PASS"
    if any(r["status"] == "FAIL" for r in results):
        overall = "FAIL"
    elif any(r["status"] == "WARN" for r in results):
        overall = "WARN"

    summary: dict[str, Any] = {
        "profile": args.profile,
        "overall_status": overall,
        "step_count": len(results),
        "steps": results,
    }

    if args.compare and Path(args.compare).exists():
        prev = json.loads(Path(args.compare).read_text(encoding="utf-8"))
        prev_map = {s["id"]: s["status"] for s in prev.get("steps", [])}
        summary["deltas"] = [
            {"id": r["id"], "before": prev_map.get(r["id"], "NEW"), "after": r["status"]}
            for r in results
            if prev_map.get(r["id"]) != r["status"]
        ]

    summary_path = out_dir / "summary.json"
    summary_path.write_text(json.dumps(summary, indent=2), encoding="utf-8")

    print(f"[run_analyses] profile={args.profile} overall={overall} ({len(results)} steps) -> {summary_path}")
    for r in results:
        extra = f" ({r['reason']})" if "reason" in r else ""
        print(f"  - [{r['status']}] {r['id']} ({r['duration_s']}s){extra}")

    return 0 if overall == "PASS" else (20 if overall == "WARN" else 1)


if __name__ == "__main__":
    sys.exit(main())
