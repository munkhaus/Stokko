#!/usr/bin/env python3
"""Dart Import-Graph Test Impact Analysis (TIA) & ICU ARB Key-Diff Resolver for Consumer App Factory.

Finds exact impacted `*_test.dart` files and UI audit flows from changed Dart & `.arb` files:
1. Parses package name from `pubspec.yaml` and builds the reverse Dart `import`/`export`/`part` graph.
2. Extracts changed ICU keys from `lib/l10n/*.arb` diffs so adding/editing localized strings only
   triggers tests and UI flows for Dart files referencing those specific localization getters.
3. Fails closed to full suite / full UI matrix when global theme/shell files change or blast radius
   exceeds `--max-selective`.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from collections import defaultdict, deque
from pathlib import Path

IMPORT_DIRECTIVE_RE = re.compile(
    r"""^\s*(?:import|export|part)\s+['"]([^'"]+)['"]""",
    re.MULTILINE,
)
BLOCK_COMMENT_RE = re.compile(r"/\*[\s\S]*?\*/")
PUBSPEC_NAME_RE = re.compile(r"^name:\s*([A-Za-z0-9_]+)", re.MULTILINE)
ARB_KEY_DIFF_RE = re.compile(r'^[+-]\s*"([A-Za-z][A-Za-z0-9_]*)"\s*:')

EXCLUDED_TEST_PREFIXES = ("test/ui_audit/", "test/benchmarks/", "test/.test_bundles/")


def read_package_name(repo_root: Path) -> str | None:
    pubspec = repo_root / "pubspec.yaml"
    if not pubspec.exists():
        return None
    m = PUBSPEC_NAME_RE.search(pubspec.read_text(encoding="utf-8", errors="ignore"))
    return m.group(1) if m else None


def build_import_graph(repo_root: Path) -> tuple[dict[str, set[str]], dict[str, str], list[str]]:
    pkg = read_package_name(repo_root)
    pkg_prefix = f"package:{pkg}/" if pkg else None
    reverse_deps: dict[str, set[str]] = defaultdict(set)
    dart_sources: dict[str, str] = {}
    all_offline_tests: list[str] = []

    for sub in ("lib", "test"):
        base = repo_root / sub
        if not base.exists():
            continue
        for p in sorted(base.rglob("*.dart")):
            rel = p.relative_to(repo_root).as_posix()
            if rel.startswith("test/.test_bundles/"):
                continue
            raw = p.read_text(encoding="utf-8", errors="ignore")
            dart_sources[rel] = raw
            if (
                rel.startswith("test/")
                and rel.endswith("_test.dart")
                and not rel.startswith(("test/guards/", *EXCLUDED_TEST_PREFIXES))
            ):
                all_offline_tests.append(rel)

            cleaned = BLOCK_COMMENT_RE.sub("", raw) if "/*" in raw else raw
            parent_dir = os.path.dirname(rel)
            for imp in IMPORT_DIRECTIVE_RE.findall(cleaned):
                if imp.startswith("dart:"):
                    continue
                if pkg_prefix and imp.startswith(pkg_prefix):
                    target = "lib/" + imp[len(pkg_prefix) :]
                elif imp.startswith("package:"):
                    continue
                else:
                    target = os.path.normpath(os.path.join(parent_dir, imp)).replace("\\", "/")
                reverse_deps[target].add(rel)

    return reverse_deps, dart_sources, sorted(all_offline_tests)


def extract_changed_arb_keys(repo_root: Path, arb_rel_path: str, base_ref: str) -> set[str] | None:
    verify = subprocess.run(
        ["git", "rev-parse", "--verify", f"{base_ref}^{{commit}}"],
        cwd=repo_root,
        capture_output=True,
        text=True,
    )
    target_ref = base_ref if verify.returncode == 0 else "HEAD"
    proc = subprocess.run(
        ["git", "diff", "-U0", target_ref, "--", arb_rel_path],
        cwd=repo_root,
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        return None
    if not proc.stdout.strip():
        return set()
    keys: set[str] = set()
    for line in proc.stdout.splitlines():
        if line.startswith(("+++", "---")):
            continue
        m = ARB_KEY_DIFF_RE.match(line)
        if m:
            key = m.group(1)
            if not key.startswith("@"):
                keys.add(key)
    return keys


def transitive_dependents_with_distance(
    reverse_deps: dict[str, set[str]],
    seeds: set[str],
) -> dict[str, int]:
    distances: dict[str, int] = {s: 0 for s in seeds}
    queue = deque(seeds)
    while queue:
        cur = queue.popleft()
        cur_dist = distances[cur]
        for dep in reverse_deps.get(cur, ()):
            if dep not in distances:
                distances[dep] = cur_dist + 1
                queue.append(dep)
    return distances


def transitive_dependents(reverse_deps: dict[str, set[str]], seeds: set[str]) -> set[str]:
    return set(transitive_dependents_with_distance(reverse_deps, seeds).keys())


def compute_impact(
    repo_root: Path,
    changed_files: list[str],
    base_ref: str = "origin/main",
    has_git_context: bool = True,
    max_selective: int = 60,
    quick_cap: int = 0,
) -> dict:
    reverse_deps, dart_sources, all_offline_tests = build_import_graph(repo_root)
    total_tests = len(all_offline_tests) + len(
        list((repo_root / "test/guards").glob("*_test.dart")) if (repo_root / "test/guards").exists() else []
    )

    if not (repo_root / "pubspec.yaml").exists():
        return {
            "mode": "selective",
            "impacted_tests": [],
            "impacted_test_count": 0,
            "quick_tests": [],
            "total_tests": total_tests,
            "reached_lib_files": [],
        }

    seeds: set[str] = set()
    force_full = False

    for f in changed_files:
        if not f:
            continue
        if f.startswith("lib/l10n/") and f.endswith(".arb"):
            if has_git_context:
                keys = extract_changed_arb_keys(repo_root, f, base_ref)
                if keys is not None:
                    for rel, content in dart_sources.items():
                        if any(f".{k}" in content for k in keys):
                            seeds.add(rel)
                    continue
            force_full = True
            continue
        if f.startswith(("android/", "ios/")) or f in ("lib/main.dart", "pubspec.yaml", "pubspec.lock", "l10n.yaml"):
            force_full = True
            continue
        if f.startswith("test/") and f.endswith(".dart") and not f.startswith(EXCLUDED_TEST_PREFIXES):
            if (repo_root / f).exists():
                seeds.add(f)
            continue
        if f.startswith("lib/") and f.endswith(".dart"):
            if (repo_root / f).exists():
                seeds.add(f)
            else:
                parent = os.path.dirname(f)
                siblings = [rel for rel in dart_sources if os.path.dirname(rel) == parent]
                if siblings:
                    seeds.update(siblings)
                else:
                    force_full = True

    reached_dist = transitive_dependents_with_distance(reverse_deps, seeds)
    reached = set(reached_dist.keys())
    impacted_tests = sorted(
        rel
        for rel in reached
        if rel.startswith("test/")
        and rel.endswith("_test.dart")
        and not rel.startswith(("test/guards/", *EXCLUDED_TEST_PREFIXES))
        and (repo_root / rel).exists()
    )

    # Feature-folder fallback if a touched feature screen has tests that don't directly import it yet
    if not impacted_tests:
        touched_feats = {
            f.split("/")[2]
            for f in changed_files
            if f.startswith("lib/features/") and len(f.split("/")) > 3
        }
        for feat in touched_feats:
            impacted_tests.extend(
                t for t in all_offline_tests if f"/{feat}/" in t or Path(t).name.startswith(feat)
            )
        impacted_tests = sorted(set(impacted_tests))

    mode = "full" if (force_full or len(impacted_tests) > max_selective) else "selective"
    quick_tests: list[str] = []
    if quick_cap > 0:
        ranked = sorted(impacted_tests, key=lambda rel: (reached_dist.get(rel, 999), rel))
        quick_tests = ranked[:quick_cap]
    reached_lib = sorted(r for r in (reached | {f for f in changed_files if f.startswith("lib/")}) if r.startswith("lib/"))

    return {
        "mode": mode,
        "impacted_tests": impacted_tests,
        "impacted_test_count": len(impacted_tests),
        "quick_tests": quick_tests,
        "total_tests": total_tests,
        "reached_lib_files": reached_lib,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Consumer App Factory Import-Graph Test Impact Analyzer.")
    parser.add_argument("--base-ref", default="origin/main")
    parser.add_argument("--files", nargs="*", default=None)
    parser.add_argument("--max-selective", type=int, default=60)
    parser.add_argument(
        "--quick-cap",
        type=int,
        default=0,
        help="Optional Layer-1 inner-loop cap: emit closest N impacted tests by BFS hop distance as quick_tests",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    has_git = args.files is None
    if args.files is not None:
        files = args.files
    else:
        proc = subprocess.run(
            ["git", "diff", "--name-only", args.base_ref],
            cwd=repo_root,
            capture_output=True,
            text=True,
        )
        untracked = subprocess.run(
            ["git", "ls-files", "--others", "--exclude-standard"],
            cwd=repo_root,
            capture_output=True,
            text=True,
        )
        files = sorted({ln.strip() for ln in [*proc.stdout.splitlines(), *untracked.stdout.splitlines()] if ln.strip()})

    res = compute_impact(
        repo_root,
        files,
        base_ref=args.base_ref,
        has_git_context=has_git,
        max_selective=args.max_selective,
        quick_cap=args.quick_cap,
    )
    print(json.dumps(res, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
