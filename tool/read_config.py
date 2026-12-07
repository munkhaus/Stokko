#!/usr/bin/env python3
"""Read any dotted key from app_factory.yaml (single source of truth for CI & tools).

Usage:
  python3 tool/read_config.py architecture.flutter_version
  python3 tool/read_config.py --config examples/calorie_counter.app_factory.yaml ui_audit.min_ux_score
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from validate_factory_config import load_yaml_file


def get_nested(data: dict, dotted_key: str):
    cur = data
    for part in dotted_key.split("."):
        if not isinstance(cur, dict) or part not in cur:
            raise KeyError(f"Key '{dotted_key}' not found in config")
        cur = cur[part]
    return cur


def main() -> int:
    parser = argparse.ArgumentParser(description="Read a dotted key from app_factory.yaml.")
    parser.add_argument("key", help="Dotted key path, e.g. architecture.flutter_version")
    parser.add_argument("--config", default="app_factory.yaml")
    parser.add_argument("--json", action="store_true", help="Emit JSON representation")
    args = parser.parse_args()

    cfg = load_yaml_file(Path(args.config))
    val = get_nested(cfg, args.key)
    if args.json or isinstance(val, (dict, list)):
        print(json.dumps(val))
    else:
        print(val)
    return 0


if __name__ == "__main__":
    sys.exit(main())
