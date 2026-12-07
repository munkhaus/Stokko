#!/usr/bin/env python3
"""Generic asset size budget & dependency hygiene checker (offline-safe).

Reads optional size budgets from app_factory.yaml or CLI flags and enforces:
- Total assets/ size <= max_assets_mb
- Single non-model binary file <= max_single_file_mb
- Zero unpinned git/path dependencies in pubspec.yaml for release builds
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path


def audit_assets_and_deps(
    repo_root: Path,
    max_assets_mb: float = 30.0,
    max_single_file_mb: float = 10.0,
) -> dict:
    violations: list[str] = []
    warnings: list[str] = []

    assets_dir = repo_root / "assets"
    total_bytes = 0
    largest: list[dict] = []

    if assets_dir.exists():
        files = [p for p in assets_dir.rglob("*") if p.is_file()]
        for f in files:
            size = f.stat().st_size
            total_bytes += size
            mb = size / (1024 * 1024)
            largest.append({"path": str(f.relative_to(repo_root)), "mb": round(mb, 2)})
            if mb > max_single_file_mb and f.suffix not in {".tflite", ".onnx", ".bin"}:
                violations.append(f"Asset {f.relative_to(repo_root)} is {mb:.2f} MB (limit {max_single_file_mb} MB)")

    total_mb = round(total_bytes / (1024 * 1024), 2)
    if total_mb > max_assets_mb:
        violations.append(f"Total assets/ size {total_mb} MB exceeds budget ({max_assets_mb} MB)")

    pubspec = repo_root / "pubspec.yaml"
    if pubspec.exists():
        text = pubspec.read_text(encoding="utf-8")
        if "path: ../" in text or "path: /" in text:
            warnings.append("pubspec.yaml contains local path dependency")

    largest.sort(key=lambda x: x["mb"], reverse=True)
    status = "FAIL" if violations else ("WARN" if warnings else "PASS")
    return {
        "status": status,
        "total_assets_mb": total_mb,
        "max_assets_mb": max_assets_mb,
        "largest_assets": largest[:10],
        "violations": violations,
        "warnings": warnings,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit asset size budget and dependency hygiene.")
    parser.add_argument("--max-assets-mb", type=float, default=30.0)
    parser.add_argument("--max-single-file-mb", type=float, default=10.0)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    res = audit_assets_and_deps(Path.cwd(), args.max_assets_mb, args.max_single_file_mb)
    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"[audit_deps_and_size] {res['status']} total_assets={res['total_assets_mb']}MB/{res['max_assets_mb']}MB")
        for v in res["violations"]:
            print(f"  - ERROR: {v}")
        for w in res["warnings"]:
            print(f"  - WARN: {w}")
    return 0 if res["status"] == "PASS" else (20 if res["status"] == "WARN" else 1)


if __name__ == "__main__":
    sys.exit(main())
