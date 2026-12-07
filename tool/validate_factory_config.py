#!/usr/bin/env python3
"""Meta-validator for Consumer App Factory config, skills, packs, and WCAG contrast.

Pure Python stdlib (zero pip dependencies) with lightweight YAML subset parser
fallback when PyYAML is unavailable.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Any

try:
    import yaml  # type: ignore
except ImportError:  # pragma: no cover
    yaml = None


REQUIRED_TOP_KEYS = [
    "schema_version",
    "app",
    "differentiation",
    "architecture",
    "packs",
    "l10n",
    "design",
    "ui_audit",
    "ci",
]

VALID_DIFFERENTIATION_PILLARS = {
    "price_fairness",
    "creative_composition",
    "friction_killer",
    "craft_and_taste",
    "privacy_and_trust",
}

SECRET_PATTERNS = [
    re.compile(r"sk-[A-Za-z0-9]{20,}"),
    re.compile(r"AIza[0-9A-Za-z\-_]{35}"),
    re.compile(r"ghp_[A-Za-z0-9]{36}"),
    re.compile(r"-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----"),
]

VALID_CATEGORIES = {
    "health_fitness",
    "finance",
    "productivity",
    "lifestyle",
    "food_drink",
    "utilities",
}
VALID_STAGES = {"v0.1_walking_skeleton", "v0.5_beta_polish", "v1.0_store_ready"}
VALID_STORAGE = {"local_only", "local_first_supabase", "supabase", "firebase"}
VALID_AUTH = {"none", "apple_google", "apple_google_email", "passkey"}
VALID_MONETIZATION = {"free", "one_time", "freemium_trial", "hard_paywall_trial"}
VALID_TELEMETRY = {"none", "privacy_first", "full_funnel"}


def _parse_scalar(raw: str) -> Any:
    val = raw.split(" #", 1)[0].strip()
    if not val:
        return ""
    if (val.startswith('"') and val.endswith('"')) or (val.startswith("'") and val.endswith("'")):
        return val[1:-1]
    if val == "true":
        return True
    if val == "false":
        return False
    if val == "[]":
        return []
    if val.startswith("[") and val.endswith("]"):
        inner = val[1:-1].strip()
        if not inner:
            return []
        return [_parse_scalar(item.strip()) for item in inner.split(",")]
    try:
        return int(val)
    except ValueError:
        pass
    try:
        return float(val)
    except ValueError:
        return val


def load_yaml_file(path: Path) -> dict[str, Any]:
    text = path.read_text(encoding="utf-8")
    if yaml is not None:
        data = yaml.safe_load(text)
        if not isinstance(data, dict):
            raise ValueError(f"{path} did not parse to a YAML mapping")
        return data

    # Minimal indentation-based YAML parser sufficient for app_factory.yaml
    root: dict[str, Any] = {}
    stack: list[tuple[int, Any]] = [(-1, root)]
    lines = text.splitlines()
    for idx, raw_line in enumerate(lines):
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(raw_line) - len(raw_line.lstrip(" "))
        while len(stack) > 1 and indent <= stack[-1][0]:
            stack.pop()
        parent = stack[-1][1]

        if stripped.startswith("- "):
            item_text = stripped[2:].strip()
            if not isinstance(parent, list):
                raise ValueError(f"{path}:{idx+1}: unexpected list item")
            if ":" in item_text and not item_text.startswith(('"', "'")):
                k, v = item_text.split(":", 1)
                obj: dict[str, Any] = {k.strip(): _parse_scalar(v)}
                parent.append(obj)
                stack.append((indent + 1, obj))
            else:
                parent.append(_parse_scalar(item_text))
        else:
            key, _, rest = stripped.partition(":")
            key = key.strip()
            rest = rest.split(" #", 1)[0].strip()
            if rest == "":
                # Peek next non-empty line to decide list vs dict
                next_is_list = False
                for nxt in lines[idx + 1 :]:
                    ns = nxt.strip()
                    if not ns or ns.startswith("#"):
                        continue
                    next_is_list = ns.startswith("- ")
                    break
                container: Any = [] if next_is_list else {}
                parent[key] = container
                stack.append((indent, container))
            else:
                parent[key] = _parse_scalar(rest)
    return root


def _relative_luminance(hex_color: str) -> float:
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))

    def lin(c: float) -> float:
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def contrast_ratio(hex_a: str, hex_b: str) -> float:
    la = _relative_luminance(hex_a)
    lb = _relative_luminance(hex_b)
    lighter, darker = max(la, lb), min(la, lb)
    return (lighter + 0.05) / (darker + 0.05)


def validate_config(config_path: Path, repo_root: Path) -> list[str]:
    errors: list[str] = []
    if not config_path.exists():
        return [f"Config file not found: {config_path}"]

    try:
        cfg = load_yaml_file(config_path)
    except Exception as exc:  # noqa: BLE001
        return [f"Failed to parse {config_path}: {exc}"]

    for key in REQUIRED_TOP_KEYS:
        if key not in cfg:
            errors.append(f"{config_path}: missing required top-level key '{key}'")

    if errors:
        return errors

    app = cfg["app"]
    diff = cfg["differentiation"]
    arch = cfg["architecture"]
    l10n = cfg["l10n"]
    design = cfg["design"]
    ui_audit = cfg["ui_audit"]
    packs = cfg["packs"]

    pillars = diff.get("strategy_pillars", []) if isinstance(diff, dict) else []
    if not isinstance(pillars, list) or len(set(pillars)) < 2:
        errors.append(f"{config_path}: differentiation.strategy_pillars must declare at least 2 distinct pillars")
    else:
        for p in pillars:
            if p not in VALID_DIFFERENTIATION_PILLARS:
                errors.append(f"{config_path}: invalid differentiation pillar '{p}'")
    for field in ("unfair_advantage", "creative_combination", "anti_clone_boundary"):
        val = str(diff.get(field, "") if isinstance(diff, dict) else "").strip()
        if len(val) < 15:
            errors.append(f"{config_path}: differentiation.{field} must be a concrete statement (>= 15 chars)")

    if app.get("category") not in VALID_CATEGORIES:
        errors.append(f"{config_path}: invalid app.category '{app.get('category')}'")
    if app.get("stage") not in VALID_STAGES:
        errors.append(f"{config_path}: invalid app.stage '{app.get('stage')}'")
    if not str(app.get("website_url", "")).startswith("https://"):
        errors.append(f"{config_path}: app.website_url must start with https://")
    if arch.get("storage") not in VALID_STORAGE:
        errors.append(f"{config_path}: invalid architecture.storage '{arch.get('storage')}'")
    if arch.get("auth") not in VALID_AUTH:
        errors.append(f"{config_path}: invalid architecture.auth '{arch.get('auth')}'")
    if arch.get("monetization") not in VALID_MONETIZATION:
        errors.append(f"{config_path}: invalid architecture.monetization '{arch.get('monetization')}'")
    if arch.get("telemetry") not in VALID_TELEMETRY:
        errors.append(f"{config_path}: invalid architecture.telemetry '{arch.get('telemetry')}'")

    # Cross-field compliance invariants
    if arch.get("ai_features") is True and "pack-ai-vision" not in packs:
        errors.append(f"{config_path}: architecture.ai_features is true, so 'pack-ai-vision' must be in packs")
    if app.get("category") == "health_fitness" and "pack-health-nutrition" not in packs:
        errors.append(f"{config_path}: health_fitness category requires 'pack-health-nutrition' in packs")
    if app.get("category") == "finance" and "pack-finance-budget" not in packs:
        errors.append(f"{config_path}: finance category requires 'pack-finance-budget' in packs")

    # Verify declared packs exist
    packs_dir = repo_root / ".agents" / "packs"
    for pack in packs:
        pack_file = packs_dir / pack / "PACK.md"
        if not pack_file.exists():
            errors.append(f"{config_path}: declared pack '{pack}' missing {pack_file.relative_to(repo_root)}")

    # L10n invariants
    locales = l10n.get("locales", [])
    if l10n.get("default_locale") not in locales:
        errors.append(f"{config_path}: l10n.default_locale '{l10n.get('default_locale')}' not in l10n.locales")

    # Design & WCAG contrast invariants
    hex_re = re.compile(r"^#[0-9A-Fa-f]{6}$")
    for field in ("primary_hex", "accent_hex", "surface_dark_hex", "surface_light_hex"):
        val = str(design.get(field, ""))
        if not hex_re.match(val):
            errors.append(f"{config_path}: design.{field} '{val}' must be #RRGGBB")

    if float(design.get("min_touch_target_dp", 0)) < 44:
        errors.append(f"{config_path}: design.min_touch_target_dp must be >= 44")

    if not errors:
        dark_ratio = contrast_ratio(design["primary_hex"], design["surface_dark_hex"])
        light_ratio = contrast_ratio(design["primary_hex"], design["surface_light_hex"])
        if dark_ratio < 3.0:
            errors.append(
                f"{config_path}: primary_hex vs surface_dark_hex contrast {dark_ratio:.2f}:1 < 3.0:1 UI minimum"
            )
        if light_ratio < 3.0:
            errors.append(
                f"{config_path}: primary_hex vs surface_light_hex contrast {light_ratio:.2f}:1 < 3.0:1 UI minimum"
            )

    if float(ui_audit.get("min_ux_score", 0)) < 80:
        errors.append(f"{config_path}: ui_audit.min_ux_score must be >= 80")

    return errors


def validate_skills_and_packs(repo_root: Path) -> list[str]:
    errors: list[str] = []
    agents_md = repo_root / "AGENTS.md"
    if not agents_md.exists():
        return ["Missing AGENTS.md at repository root"]

    agents_text = agents_md.read_text(encoding="utf-8")
    if len(agents_text.encode("utf-8")) > 6500:
        errors.append(f"AGENTS.md exceeds 6.5 KB context budget ({len(agents_text.encode('utf-8'))} bytes)")

    skills_dir = repo_root / ".agents" / "skills"
    if not skills_dir.exists():
        return ["Missing .agents/skills directory"]

    skill_dirs = sorted(p for p in skills_dir.iterdir() if p.is_dir())
    if not skill_dirs:
        errors.append("No skills found in .agents/skills/")

    for sdir in skill_dirs:
        skill_md = sdir / "SKILL.md"
        if not skill_md.exists():
            errors.append(f"Skill directory missing SKILL.md: {sdir.name}")
            continue
        text = skill_md.read_text(encoding="utf-8")
        lines = text.splitlines()
        if len(lines) > 250:
            errors.append(f"{skill_md.relative_to(repo_root)} exceeds 250-line budget ({len(lines)} lines)")
        if not text.startswith("---\n") or f"name: {sdir.name}" not in text[:400]:
            errors.append(f"{skill_md.relative_to(repo_root)} missing valid YAML frontmatter name: {sdir.name}")
        if "## Output Contract" not in text:
            errors.append(f"{skill_md.relative_to(repo_root)} missing '## Output Contract' section")
        if sdir.name not in agents_text:
            errors.append(f"Skill '{sdir.name}' is not indexed in AGENTS.md")
        for pat in SECRET_PATTERNS:
            if pat.search(text):
                errors.append(f"Potential secret detected in {skill_md.relative_to(repo_root)}")

    # Check relative markdown links in skills & AGENTS.md
    link_re = re.compile(r"\[[^\]]+\]\(([^)#]+)\)")
    check_files = [agents_md] + [d / "SKILL.md" for d in skill_dirs if (d / "SKILL.md").exists()]
    for md_file in check_files:
        content = md_file.read_text(encoding="utf-8")
        for match in link_re.finditer(content):
            target = match.group(1).strip()
            if target.startswith(("http://", "https://", "mailto:")):
                continue
            resolved = (md_file.parent / target).resolve()
            if not resolved.exists():
                errors.append(
                    f"Broken link in {md_file.relative_to(repo_root)}: '{target}'"
                )

    # Verify tool/analyses_manifest.json SSoT references existing local scripts
    manifest_path = repo_root / "tool" / "analyses_manifest.json"
    if manifest_path.exists():
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        for step in manifest.get("automated_steps", []):
            cmd = step.get("command", [])
            if len(cmd) >= 2 and cmd[1].startswith("tool/"):
                script_file = repo_root / cmd[1]
                if not script_file.exists():
                    errors.append(f"analyses_manifest.json step '{step['id']}' references missing script '{cmd[1]}'")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate Consumer App Factory config, skills, and packs.")
    parser.add_argument("--config", default="app_factory.yaml", help="Path to app_factory.yaml")
    parser.add_argument("--all-examples", action="store_true", help="Validate app_factory.yaml and all examples/*.yaml")
    parser.add_argument("--json", action="store_true", help="Emit JSON output")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    errors: list[str] = []

    configs = [repo_root / args.config]
    if args.all_examples:
        examples_dir = repo_root / "examples"
        if examples_dir.exists():
            configs.extend(sorted(examples_dir.glob("*.yaml")))

    for cfg_path in configs:
        errors.extend(validate_config(cfg_path, repo_root))

    errors.extend(validate_skills_and_packs(repo_root))

    result = {
        "status": "PASS" if not errors else "FAIL",
        "configs_checked": [str(p.relative_to(repo_root)) if p.is_relative_to(repo_root) else str(p) for p in configs],
        "error_count": len(errors),
        "errors": errors,
    }
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        print(f"[validate_factory_config] {result['status']} ({len(configs)} configs checked, {len(errors)} errors)")
        for err in errors:
            print(f"  - ERROR: {err}")

    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
