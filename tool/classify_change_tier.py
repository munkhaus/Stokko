#!/usr/bin/env python3
"""Manifest-aware 5-tier CI change classifier (docs | version-bump | tooling | minor | major).

Reads flutter_version, smoke flags, and high_risk_paths from app_factory.yaml.
Fails closed to 'major' when git base ref is unavailable.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

from check_high_risk import find_high_risk_matches
from validate_factory_config import load_yaml_file


def classify_files(changed_files: list[str], cfg: dict, pubspec_version_only: bool = False) -> dict:
    ci_cfg = cfg.get("ci", {})
    high_risk_patterns = ci_cfg.get("high_risk_paths", [])
    high_risk_matches = find_high_risk_matches(changed_files, high_risk_patterns)

    if not changed_files:
        tier = "docs"
    else:
        has_major = False
        has_minor = False
        has_tooling = False
        has_version_bump = False
        has_non_doc = False

        for f in changed_files:
            if f.startswith(("android/", "ios/", "lib/core/data/")) or f in (
                "pubspec.lock",
                "lib/core/services/subscription_service.dart",
            ):
                has_major = True
                has_non_doc = True
            elif f == "pubspec.yaml":
                if pubspec_version_only:
                    has_version_bump = True
                else:
                    has_major = True
                has_non_doc = True
            elif f.startswith(("fastlane/", "docs/version.json")):
                has_version_bump = True
                has_non_doc = True
            elif f.startswith(("lib/", "test/", "assets/", "l10n.yaml")):
                has_minor = True
                has_non_doc = True
            elif f.startswith(("tool/", ".github/workflows/", "app_factory.yaml")):
                has_tooling = True
                has_non_doc = True
            elif f.startswith(("docs/", ".agents/")) or f.endswith(".md"):
                continue
            else:
                has_minor = True
                has_non_doc = True

        if has_major:
            tier = "major"
        elif has_minor:
            tier = "minor"
        elif has_tooling:
            tier = "tooling"
        elif has_version_bump and has_non_doc:
            tier = "version-bump"
        else:
            tier = "docs"

    ui_touched = any(
        f.startswith(("lib/features/", "lib/shared/", "lib/core/theme/", "lib/l10n/", "lib/main.dart", "assets/"))
        for f in changed_files
    )

    return {
        "tier": tier,
        "high_risk": bool(high_risk_matches),
        "high_risk_count": len(high_risk_matches),
        "needs_analyze": tier in ("tooling", "minor", "major"),
        "needs_test_suite": tier in ("minor", "major"),
        "needs_android_smoke": tier == "major" and bool(ci_cfg.get("android_compile_smoke_on_major", True)),
        "needs_ios_smoke": tier == "major" and bool(ci_cfg.get("ios_compile_smoke_on_major", True)),
        "needs_ui_audit": ui_touched or tier == "major",
        "needs_pre_pr_reviewer": tier == "major" or len(changed_files) > 6 or bool(high_risk_matches),
    }


def _git_changed_files(base_ref: str, repo_root: Path) -> tuple[list[str] | None, bool]:
    rev = subprocess.run(["git", "rev-parse", "--verify", base_ref], cwd=repo_root, capture_output=True, text=True)
    if rev.returncode != 0:
        return None, False
    diff = subprocess.run(["git", "diff", "--name-only", f"{base_ref}...HEAD"], cwd=repo_root, capture_output=True, text=True)
    if diff.returncode != 0:
        return None, False
    files = [line.strip() for line in diff.stdout.splitlines() if line.strip()]

    pubspec_version_only = False
    if "pubspec.yaml" in files:
        pdiff = subprocess.run(["git", "diff", "-U0", f"{base_ref}...HEAD", "--", "pubspec.yaml"], cwd=repo_root, capture_output=True, text=True)
        changed_lines = [
            ln[1:].strip()
            for ln in pdiff.stdout.splitlines()
            if ln.startswith(("+", "-")) and not ln.startswith(("+++", "---"))
        ]
        pubspec_version_only = bool(changed_lines) and all(ln.startswith("version:") for ln in changed_lines)
    return files, pubspec_version_only


def main() -> int:
    parser = argparse.ArgumentParser(description="Classify change tier from git diff or explicit file list.")
    parser.add_argument("--config", default="app_factory.yaml")
    parser.add_argument("--base-ref", default="origin/main")
    parser.add_argument("--files", nargs="*", default=None, help="Explicit list of changed files (for testing)")
    parser.add_argument("--pubspec-version-only", action="store_true")
    parser.add_argument("--github-output", action="store_true", help="Print key=value lines for $GITHUB_OUTPUT")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    cfg = load_yaml_file(Path(args.config))

    if args.files is not None:
        result = classify_files(args.files, cfg, pubspec_version_only=args.pubspec_version_only)
    else:
        files, pv_only = _git_changed_files(args.base_ref, repo_root)
        if files is None:
            # Fail closed to major
            ci_cfg = cfg.get("ci", {})
            result = {
                "tier": "major",
                "high_risk": True,
                "high_risk_count": 0,
                "needs_analyze": True,
                "needs_test_suite": True,
                "needs_android_smoke": bool(ci_cfg.get("android_compile_smoke_on_major", True)),
                "needs_ios_smoke": bool(ci_cfg.get("ios_compile_smoke_on_major", True)),
                "needs_ui_audit": True,
                "needs_pre_pr_reviewer": True,
            }
        else:
            result = classify_files(files, cfg, pubspec_version_only=pv_only)

    if args.github_output:
        for k, v in result.items():
            val = str(v).lower() if isinstance(v, bool) else str(v)
            print(f"{k}={val}")
    else:
        print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
