#!/usr/bin/env python3
"""Comment- & string-aware Dart static architecture, security & design guard.

Fixes the brittle regex-scanning weakness in legacy guards by stripping comments
properly, reading allowed typography_scale and ratchets from app_factory.yaml,
and enforcing:
- Zero Flutter/SQLite imports inside lib/core/domain/
- Zero bare print(), cleartext http:// (except localhost), or embedded API keys
- Zero MaterialTapTargetSize.shrinkWrap or VisualDensity.compact
- Typography fontSize literals constrained to app_factory.yaml design.typography_scale
- Empty catch block detection and max-LOC file ratchet
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

from validate_factory_config import load_yaml_file

SECRET_RE = re.compile(r"(sk-[A-Za-z0-9]{20,}|AIza[0-9A-Za-z\-_]{35}|ghp_[A-Za-z0-9]{36})")
FONTSIZE_RE = re.compile(r"\bfontSize\s*:\s*([0-9]+(?:\.[0-9]+)?)")
EMPTY_CATCH_RE = re.compile(r"\bcatch\s*\([^)]*\)\s*\{\s*\}")
PRINT_RE = re.compile(r"(^|[^\w.])print\s*\(")


def strip_dart_comments(source: str) -> str:
    """Remove // line comments and /* */ block comments while preserving string literals and line numbers."""
    out: list[str] = []
    i = 0
    n = len(source)
    while i < n:
        ch = source[i]
        nxt = source[i + 1] if i + 1 < n else ""
        # String literal ('...' or "...")
        if ch in ("'", '"'):
            quote = ch
            out.append(ch)
            i += 1
            while i < n:
                c = source[i]
                out.append(c)
                if c == "\\" and i + 1 < n:
                    i += 1
                    out.append(source[i])
                elif c == quote:
                    i += 1
                    break
                i += 1
            continue
        # Line comment
        if ch == "/" and nxt == "/":
            while i < n and source[i] != "\n":
                i += 1
            continue
        # Block comment (preserve newlines for line numbering)
        if ch == "/" and nxt == "*":
            i += 2
            while i < n - 1 and not (source[i] == "*" and source[i + 1] == "/"):
                if source[i] == "\n":
                    out.append("\n")
                i += 1
            i += 2
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def scan_dart_tree(lib_dir: Path, cfg: dict, max_file_loc: int = 1000) -> list[str]:
    violations: list[str] = []
    if not lib_dir.exists():
        return violations

    allowed_sizes = {float(x) for x in cfg.get("design", {}).get("typography_scale", [12, 14, 16, 20, 24, 32])}

    for dart_file in sorted(lib_dir.rglob("*.dart")):
        if dart_file.name.endswith((".g.dart", ".freezed.dart")) or dart_file.name.startswith("app_localizations"):
            continue
        raw = dart_file.read_text(encoding="utf-8")
        cleaned = strip_dart_comments(raw)
        rel = dart_file.relative_to(lib_dir.parent) if lib_dir.parent in dart_file.parents else dart_file
        rel_posix = rel.as_posix()
        is_kit_design_system = rel_posix.endswith("kit_ui/lib/design_system.dart")
        lines = cleaned.splitlines()

        if not is_kit_design_system and len(lines) > max_file_loc:
            violations.append(f"{rel}: {len(lines)} LOC exceeds max_file_loc ratchet ({max_file_loc})")

        if EMPTY_CATCH_RE.search(cleaned):
            violations.append(f"{rel}: empty catch block detected")

        for chip_match in re.finditer(r"ChipThemeData\s*\(([\s\S]*?)\)\s*,", cleaned):
            block = chip_match.group(1)
            if "labelStyle" in block and "color:" not in block:
                violations.append(
                    f"{rel}: ChipThemeData sets labelStyle without an explicit color (risk of white-on-white chips)"
                )

        is_domain = "lib/core/domain/" in rel_posix
        for idx, line in enumerate(lines, start=1):
            if is_domain and ("package:flutter/" in line or "package:sqflite/" in line):
                violations.append(f"{rel}:{idx}: pure domain layer must not import Flutter or SQLite")
            if PRINT_RE.search(line):
                violations.append(f"{rel}:{idx}: bare print() not allowed in lib/")
            if "http://" in line and "http://localhost" not in line and "http://127.0.0.1" not in line:
                violations.append(f"{rel}:{idx}: cleartext http:// URL not allowed")
            if SECRET_RE.search(line):
                violations.append(f"{rel}:{idx}: potential embedded secret/API key")
            if "MaterialTapTargetSize.shrinkWrap" in line:
                violations.append(f"{rel}:{idx}: MaterialTapTargetSize.shrinkWrap violates >=44dp touch target rule")
            if "VisualDensity.compact" in line:
                violations.append(f"{rel}:{idx}: VisualDensity.compact violates >=44dp touch target rule")
            if not is_kit_design_system:
                for m in FONTSIZE_RE.finditer(line):
                    size = float(m.group(1))
                    if size not in allowed_sizes:
                        violations.append(f"{rel}:{idx}: fontSize {size} not in app_factory.yaml typography_scale {sorted(allowed_sizes)}")

    return violations


def main() -> int:
    parser = argparse.ArgumentParser(description="Run comment-aware Dart static architecture & hygiene guards.")
    parser.add_argument("--config", default="app_factory.yaml")
    parser.add_argument("--lib-dir", default="lib")
    parser.add_argument("--max-file-loc", type=int, default=1000)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    cfg = load_yaml_file(Path(args.config))
    violations = scan_dart_tree(Path(args.lib_dir), cfg, max_file_loc=args.max_file_loc)
    payload = {"status": "PASS" if not violations else "FAIL", "violation_count": len(violations), "violations": violations}
    if args.json:
        print(json.dumps(payload, indent=2))
    else:
        print(f"[dart_static_guards] {payload['status']} ({len(violations)} violations)")
        for v in violations:
            print(f"  - {v}")
    return 0 if not violations else 1


if __name__ == "__main__":
    sys.exit(main())
