#!/usr/bin/env python3
"""Scope-smart UI audit resolver reading profiles & flows from app_factory.yaml + Import-Graph TIA.

- Maps changed `lib/features/<x>/` files (and localized `lib/l10n/*.arb`, `lib/shared/`, or `lib/core/`
  files via transitive reverse-import tracing when a live workspace `pubspec.yaml` is present) to
  matching flows on 2 profiles (fast PR gate).
- Skips UI audit (`mode=skip`) when pure backend/domain/service edits touch zero UI screens.
- Fails closed to the FULL matrix (Light/Dark/2.0x/RTL) whenever global theme, `main.dart`, visual
  assets, `test/ui_audit/`, `app_factory.yaml`, or unmapped/cross-app files change.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from select_affected_tests import compute_impact
from validate_factory_config import load_yaml_file


def resolve_scope(
    changed_files: list[str],
    cfg: dict,
    repo_root: Path | None = None,
    base_ref: str = "origin/main",
    has_git_context: bool = False,
) -> dict:
    ui_cfg = cfg.get("ui_audit", {})
    all_profiles = [p["id"] for p in ui_cfg.get("profiles", []) if isinstance(p, dict) and "id" in p]
    all_flows = list(ui_cfg.get("flows", []))

    if not changed_files:
        return {"mode": "skip", "profiles": [], "flows": [], "reason": "no changed files"}

    global_full_triggers = ("lib/main.dart", "lib/core/theme/", "assets/", "test/ui_audit/", "app_factory.yaml")
    for f in changed_files:
        if f.startswith(global_full_triggers) or f in global_full_triggers:
            return {
                "mode": "full_matrix",
                "profiles": all_profiles,
                "flows": all_flows,
                "reason": f"global theme/shell/asset/harness path touched: {f}",
            }

    has_live_app = repo_root is not None and (repo_root / "pubspec.yaml").exists() and (repo_root / "lib").exists()

    # Without a live app tree on disk (e.g. template repo unit test), fail closed on shared/core/l10n
    if not has_live_app:
        legacy_full = ("lib/shared/", "lib/core/", "lib/l10n/")
        for f in changed_files:
            if f.startswith(legacy_full):
                return {
                    "mode": "full_matrix",
                    "profiles": all_profiles,
                    "flows": all_flows,
                    "reason": f"shared/global path touched without live import graph: {f}",
                }
        candidate_files = list(changed_files)
    else:
        # If any changed shared/core file doesn't exist on disk, fail closed
        for f in changed_files:
            if f.startswith(("lib/shared/", "lib/core/", "lib/l10n/")) and not (repo_root / f).exists():
                return {
                    "mode": "full_matrix",
                    "profiles": all_profiles,
                    "flows": all_flows,
                    "reason": f"deleted or unresolvable shared/core path: {f}",
                }
        tia = compute_impact(repo_root, changed_files, base_ref=base_ref, has_git_context=has_git_context)
        candidate_files = tia["reached_lib_files"]

    matched_flows: list[str] = []
    unmapped = False
    for f in candidate_files:
        if f.startswith("lib/features/"):
            parts = f.split("/")
            feature = parts[2] if len(parts) > 2 else ""
            hits = [fl for fl in all_flows if feature and (feature in fl or fl in feature)]
            if hits:
                for h in hits:
                    if h not in matched_flows:
                        matched_flows.append(h)
            else:
                unmapped = True

    if unmapped:
        return {
            "mode": "full_matrix",
            "profiles": all_profiles,
            "flows": all_flows,
            "reason": "unmapped feature impacted (fail-closed)",
        }

    if not matched_flows:
        # Pure backend/domain/service/test change with zero UI feature consumers (if no lib/shared/ widget touched)
        if has_live_app and not any(f.startswith("lib/shared/") for f in changed_files):
            return {
                "mode": "skip",
                "profiles": [],
                "flows": [],
                "reason": "pure non-UI change with 0 impacted feature screens",
            }
        return {
            "mode": "full_matrix",
            "profiles": all_profiles,
            "flows": all_flows,
            "reason": "shared widget or non-feature UI change without narrow flow match (fail-closed)",
        }

    if all_flows and len(matched_flows) > max(2, (len(all_flows) * 2) // 3):
        return {
            "mode": "full_matrix",
            "profiles": all_profiles,
            "flows": all_flows,
            "reason": f"broad cross-feature UI impact ({len(matched_flows)}/{len(all_flows)} flows)",
        }

    scoped_profiles = all_profiles[:2] if len(all_profiles) >= 2 else all_profiles
    return {
        "mode": "scoped",
        "profiles": scoped_profiles,
        "flows": matched_flows,
        "reason": f"scoped to impacted feature flows ({', '.join(matched_flows)})",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Resolve UI audit scope from changed files and app_factory.yaml.")
    parser.add_argument("--config", default="app_factory.yaml")
    parser.add_argument("--base-ref", default="origin/main")
    parser.add_argument("--files", nargs="*", default=[])
    parser.add_argument("--from-git", action="store_true")
    parser.add_argument("--github-output", action="store_true")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    cfg = load_yaml_file(Path(args.config))
    res = resolve_scope(
        args.files,
        cfg,
        repo_root=repo_root,
        base_ref=args.base_ref,
        has_git_context=args.from_git,
    )
    if args.github_output:
        print(f"mode={res['mode']}")
        print(f"profiles={','.join(res['profiles'])}")
        print(f"flows={','.join(res['flows'])}")
    else:
        print(json.dumps(res, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
