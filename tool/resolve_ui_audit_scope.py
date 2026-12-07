#!/usr/bin/env python3
"""Scope-smart UI audit resolver reading profiles & flows directly from app_factory.yaml.

Maps changed lib/features/<x>/ files to matching flows on 2 profiles (fast PR gate),
and fails closed to the FULL matrix (Light/Dark/2.0x/RTL/Tablet) whenever shared UI,
theme, l10n, main.dart, assets, or unmapped files change.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from validate_factory_config import load_yaml_file


def resolve_scope(changed_files: list[str], cfg: dict) -> dict:
    ui_cfg = cfg.get("ui_audit", {})
    all_profiles = [p["id"] for p in ui_cfg.get("profiles", []) if isinstance(p, dict) and "id" in p]
    all_flows = list(ui_cfg.get("flows", []))

    if not changed_files:
        return {"mode": "skip", "profiles": [], "flows": [], "reason": "no changed files"}

    full_triggers = ("lib/main.dart", "lib/shared/", "lib/core/", "lib/l10n/", "assets/", "test/ui_audit/", "app_factory.yaml")
    for f in changed_files:
        if f.startswith(full_triggers) or f in full_triggers:
            return {
                "mode": "full_matrix",
                "profiles": all_profiles,
                "flows": all_flows,
                "reason": f"shared/global path touched: {f}",
            }

    matched_flows: list[str] = []
    unmapped = False
    for f in changed_files:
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

    if unmapped or not matched_flows:
        return {
            "mode": "full_matrix",
            "profiles": all_profiles,
            "flows": all_flows,
            "reason": "unmapped feature or non-feature change (fail-closed)",
        }

    scoped_profiles = all_profiles[:2] if len(all_profiles) >= 2 else all_profiles
    return {
        "mode": "scoped",
        "profiles": scoped_profiles,
        "flows": matched_flows,
        "reason": f"scoped to matched feature flows ({', '.join(matched_flows)})",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Resolve UI audit scope from changed files and app_factory.yaml.")
    parser.add_argument("--config", default="app_factory.yaml")
    parser.add_argument("--files", nargs="*", default=[])
    parser.add_argument("--github-output", action="store_true")
    args = parser.parse_args()

    cfg = load_yaml_file(Path(args.config))
    res = resolve_scope(args.files, cfg)
    if args.github_output:
        print(f"mode={res['mode']}")
        print(f"profiles={','.join(res['profiles'])}")
        print(f"flows={','.join(res['flows'])}")
    else:
        print(json.dumps(res, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
