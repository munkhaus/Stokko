#!/usr/bin/env python3
"""Manifest-aware 5-tier CI & Import-Graph Test Impact classifier (docs | version-bump | tooling | minor | major).

Reads flutter_version, smoke flags, and high_risk_paths from app_factory.yaml.
- Scales CI test shards dynamically (`[1]` when < 50 test files, `[1, 2, 3]` when >= 50).
- Differentiates `minor` PR iterations (`selective` TIA tests) from `main` merge / `major`
  (`full` sharded suite run ONCE, deduplicating `push` after an already-full PR merge).
- Fails closed to 'major' when git base ref is unavailable.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

from check_high_risk import find_high_risk_matches
from select_affected_tests import compute_impact
from validate_factory_config import load_yaml_file

MERGED_PR_SUBJECT_RE = re.compile(r"\(#[0-9]+\)\s*$")


def _count_repo_tests(repo_root: Path | None) -> int:
    if repo_root is None or not (repo_root / "test").exists():
        return 0
    return sum(
        1
        for p in (repo_root / "test").rglob("*_test.dart")
        if not any(part in p.as_posix() for part in ("/benchmarks/", "/ui_audit/", "/.test_bundles/"))
    )


def classify_files(
    changed_files: list[str],
    cfg: dict,
    pubspec_version_only: bool = False,
    repo_root: Path | None = None,
    base_ref: str = "origin/main",
    has_git_context: bool = False,
    event_name: str = "pull_request",
    commit_subject: str = "",
) -> dict:
    ci_cfg = cfg.get("ci", {})
    high_risk_patterns = ci_cfg.get("high_risk_paths", [])
    high_risk_matches = find_high_risk_matches(changed_files, high_risk_patterns)
    high_risk = bool(high_risk_matches)

    if not changed_files:
        tier = "docs"
    else:
        has_major = False
        has_minor = False
        has_tooling = False
        has_version_bump = False
        has_non_doc = False

        for f in changed_files:
            if (
                f.startswith(("android/", "ios/"))
                or f in (
                    "pubspec.lock",
                    "lib/core/data/database_helper.dart",
                    "lib/core/services/subscription_service.dart",
                )
                or (f.startswith("lib/core/data/") and ("sqlite" in f or "migration" in f))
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

    total_tests = _count_repo_tests(repo_root)
    shard_count = 3 if total_tests >= 50 else 1
    shard_matrix = "[1,2,3]" if shard_count == 3 else "[1]"

    impacted_tests: list[str] = []
    tia_mode = "full"
    if tier == "minor" and repo_root is not None and (repo_root / "pubspec.yaml").exists():
        tia = compute_impact(
            repo_root,
            changed_files,
            base_ref=base_ref,
            has_git_context=has_git_context,
        )
        tia_mode = tia["mode"]
        impacted_tests = tia["impacted_tests"]

    needs_test_suite = tier in ("minor", "major")
    ci_test_mode = "none"
    run_selective_tests = False
    run_full_shards = False

    if needs_test_suite:
        pr_needs_full = tier == "major" or high_risk or tia_mode != "selective"
        if event_name == "push":
            if pr_needs_full and MERGED_PR_SUBJECT_RE.search(commit_subject or ""):
                ci_test_mode = "dedup_post_full_pr"
                run_full_shards = False
            else:
                ci_test_mode = "full"
                run_full_shards = True
        else:
            if pr_needs_full:
                ci_test_mode = "full"
                run_full_shards = True
            else:
                ci_test_mode = "selective"
                run_selective_tests = True

    selective_targets = ["test/guards", *impacted_tests] if (repo_root and (repo_root / "test/guards").exists()) else impacted_tests

    return {
        "tier": tier,
        "high_risk": high_risk,
        "high_risk_count": len(high_risk_matches),
        "needs_analyze": tier in ("tooling", "minor", "major"),
        "needs_test_suite": needs_test_suite,
        "ci_test_mode": ci_test_mode,
        "run_selective_tests": run_selective_tests,
        "run_full_shards": run_full_shards,
        "selective_tests": " ".join(selective_targets),
        "impacted_test_count": len(impacted_tests),
        "total_tests": total_tests,
        "shard_count": shard_count,
        "shard_matrix": shard_matrix,
        "needs_android_smoke": tier == "major" and bool(ci_cfg.get("android_compile_smoke_on_major", True)),
        "needs_ios_smoke": tier == "major" and bool(ci_cfg.get("ios_compile_smoke_on_major", True)),
        "needs_ui_audit": ui_touched or tier == "major",
        "needs_pre_pr_reviewer": tier == "major" or len(changed_files) > 6 or high_risk,
    }


def _git_changed_files(base_ref: str, repo_root: Path, event_name: str = "pull_request") -> tuple[list[str] | None, bool]:
    rev = subprocess.run(["git", "rev-parse", "--verify", base_ref], cwd=repo_root, capture_output=True, text=True)
    if rev.returncode != 0:
        return None, False
    diff_spec = [base_ref, "HEAD"] if event_name == "push" else [f"{base_ref}...HEAD"]
    diff = subprocess.run(["git", "diff", "--name-only", *diff_spec], cwd=repo_root, capture_output=True, text=True)
    if diff.returncode != 0:
        return None, False
    files = [line.strip() for line in diff.stdout.splitlines() if line.strip()]

    pubspec_version_only = False
    if "pubspec.yaml" in files:
        pdiff = subprocess.run(["git", "diff", "-U0", *diff_spec, "--", "pubspec.yaml"], cwd=repo_root, capture_output=True, text=True)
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
    parser.add_argument("--event-name", default="pull_request")
    parser.add_argument("--commit-subject", default="")
    parser.add_argument("--files", nargs="*", default=None, help="Explicit list of changed files (for testing)")
    parser.add_argument("--pubspec-version-only", action="store_true")
    parser.add_argument("--github-output", action="store_true", help="Print key=value lines for $GITHUB_OUTPUT")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    cfg = load_yaml_file(Path(args.config))

    commit_subject = args.commit_subject
    if args.event_name == "push" and not commit_subject:
        subj = subprocess.run(["git", "log", "-n", "1", "--format=%s", "HEAD"], cwd=repo_root, capture_output=True, text=True)
        if subj.returncode == 0:
            commit_subject = subj.stdout.strip()

    if args.files is not None:
        result = classify_files(
            args.files,
            cfg,
            pubspec_version_only=args.pubspec_version_only,
            repo_root=repo_root,
            base_ref=args.base_ref,
            has_git_context=False,
            event_name=args.event_name,
            commit_subject=commit_subject,
        )
    else:
        files, pv_only = _git_changed_files(args.base_ref, repo_root, event_name=args.event_name)
        if files is None:
            ci_cfg = cfg.get("ci", {})
            total_tests = _count_repo_tests(repo_root)
            shard_count = 3 if total_tests >= 50 else 1
            result = {
                "tier": "major",
                "high_risk": True,
                "high_risk_count": 0,
                "needs_analyze": True,
                "needs_test_suite": True,
                "ci_test_mode": "full",
                "run_selective_tests": False,
                "run_full_shards": True,
                "selective_tests": "",
                "impacted_test_count": 0,
                "total_tests": total_tests,
                "shard_count": shard_count,
                "shard_matrix": "[1,2,3]" if shard_count == 3 else "[1]",
                "needs_android_smoke": bool(ci_cfg.get("android_compile_smoke_on_major", True)),
                "needs_ios_smoke": bool(ci_cfg.get("ios_compile_smoke_on_major", True)),
                "needs_ui_audit": True,
                "needs_pre_pr_reviewer": True,
            }
        else:
            result = classify_files(
                files,
                cfg,
                pubspec_version_only=pv_only,
                repo_root=repo_root,
                base_ref=args.base_ref,
                has_git_context=True,
                event_name=args.event_name,
                commit_subject=commit_subject,
            )

    if args.github_output:
        for k, v in result.items():
            val = str(v).lower() if isinstance(v, bool) else str(v)
            print(f"{k}={val}")
    else:
        print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
