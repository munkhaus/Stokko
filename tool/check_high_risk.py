#!/usr/bin/env python3
"""Check changed file paths against ci.high_risk_paths in app_factory.yaml.

Eliminates duplicated regexes between auto-merge.yml and tier classifiers.
Supports rename-safe checks by accepting both current and previous filenames.
Exit code: 0 = low risk, 10 = high risk (matched at least one protected glob).
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import sys
from pathlib import Path

from validate_factory_config import load_yaml_file


def find_high_risk_matches(paths: list[str], patterns: list[str]) -> list[dict[str, str]]:
    matches: list[dict[str, str]] = []
    for raw_path in paths:
        norm = raw_path.strip().lstrip("./")
        if not norm:
            continue
        for pat in patterns:
            if fnmatch.fnmatch(norm, pat) or (pat.endswith("/*") and norm.startswith(pat[:-1])):
                matches.append({"path": norm, "pattern": pat})
                break
    return matches


def main() -> int:
    parser = argparse.ArgumentParser(description="Check changed files against ci.high_risk_paths.")
    parser.add_argument("--config", default="app_factory.yaml")
    parser.add_argument("--files", nargs="*", default=[], help="Changed file paths (include previous_filename on renames)")
    parser.add_argument("--stdin", action="store_true", help="Read newline-delimited paths from stdin")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    cfg = load_yaml_file(Path(args.config))
    patterns = cfg.get("ci", {}).get("high_risk_paths", [])
    paths = list(args.files)
    if args.stdin:
        paths.extend(line.strip() for line in sys.stdin if line.strip())

    matches = find_high_risk_matches(paths, patterns)
    payload = {"high_risk": bool(matches), "match_count": len(matches), "matches": matches}
    if args.json:
        print(json.dumps(payload, indent=2))
    else:
        print(f"high_risk={'true' if matches else 'false'}")
        for m in matches:
            print(f"  - {m['path']} (matched {m['pattern']})")
    return 10 if matches else 0


if __name__ == "__main__":
    sys.exit(main())
