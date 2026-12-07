#!/usr/bin/env bash
# 4-Layer Local Verification Gate (Layer 1 --quick / Layer 2 pre-PR)
set -euo pipefail

QUICK=false
if [[ "${1:-}" == "--quick" ]]; then
  QUICK=true
fi

echo "[fast_check] Validating factory config, skills & packs..."
python3 tool/validate_factory_config.py --config app_factory.yaml

if [[ ! -f pubspec.yaml ]]; then
  echo "[fast_check] Template mode (no pubspec.yaml) — skipping Flutter checks."
  exit 0
fi

if [[ "$QUICK" == "true" ]]; then
  echo "[fast_check --quick] Running scoped static analysis..."
  flutter analyze --no-pub
else
  echo "[fast_check] Running full static analysis + CI guards..."
  flutter analyze --fatal-infos --fatal-warnings
  if [[ -d test/guards ]]; then
    flutter test test/guards
  fi
fi
