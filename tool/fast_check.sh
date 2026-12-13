#!/usr/bin/env bash
# 4-Layer Local Verification Gate (Layer 1 --quick / Layer 2 pre-PR)
# Powered by Warm Dart Analyzer Daemon (`analyze_daemon.py`), Fail-First Memory, & Import-Graph TIA (`select_affected_tests.py`).
set -euo pipefail

QUICK=false
BASE_REF="origin/main"

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --quick|-q)
      QUICK=true
      shift
      ;;
    --base)
      BASE_REF="${2:?Missing value for --base}"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

echo "[fast_check] Layer-0: Validating factory config & comment-aware Dart static guards (<1s)..."
python3 tool/validate_factory_config.py --config app_factory.yaml
python3 tool/dart_static_guards.py --config app_factory.yaml

if [[ ! -f pubspec.yaml ]]; then
  echo "[fast_check] Template mode (no pubspec.yaml) — skipping Flutter runtime checks."
  exit 0
fi

CORES=2
if command -v nproc >/dev/null 2>&1; then
  CORES=$(nproc)
elif command -v sysctl >/dev/null 2>&1; then
  CORES=$(sysctl -n hw.ncpu 2>/dev/null || echo 2)
fi
[[ "$CORES" -lt 2 ]] && CORES=2
[[ "$CORES" -gt 6 ]] && CORES=6

NO_PUB_FLAG=""
if [[ -f ".dart_tool/package_config.json" && ".dart_tool/package_config.json" -nt "pubspec.yaml" ]]; then
  NO_PUB_FLAG="--no-pub"
fi

# Fail-First Memory: if any test failed on the previous run, re-verify it in ~2-4s BEFORE running full analysis!
python3 tool/run_bundled_tests.py ${NO_PUB_FLAG:+$NO_PUB_FLAG} --concurrency="$CORES" --fail-first-only

QUICK_CAP="${FACTORY_QUICK_CAP:-12}"
read -r TIA_MODE IMPACTED_TESTS < <(
  python3 - "$BASE_REF" "$QUICK" "$QUICK_CAP" <<'PY'
import subprocess, sys
from pathlib import Path
sys.path.insert(0, "tool")
from select_affected_tests import compute_impact

base_ref = sys.argv[1]
quick = sys.argv[2] == "true"
quick_cap = int(sys.argv[3]) if quick else 0
root = Path.cwd()
p1 = subprocess.run(["git", "diff", "--name-only", base_ref], capture_output=True, text=True)
p2 = subprocess.run(["git", "ls-files", "--others", "--exclude-standard"], capture_output=True, text=True)
files = sorted({ln.strip() for ln in [*p1.stdout.splitlines(), *p2.stdout.splitlines()] if ln.strip()})
if not files:
    print("none ")
else:
    res = compute_impact(root, files, base_ref=base_ref, has_git_context=True, quick_cap=quick_cap)
    if quick and res.get("quick_tests") and (res["mode"] == "full" or len(res.get("impacted_tests", [])) > quick_cap):
        print(f"quick_capped {' '.join(res['quick_tests'])}")
    else:
        print(f"{res['mode']} {' '.join(res['impacted_tests'])}")
PY
) || { TIA_MODE="full"; IMPACTED_TESTS=""; }

if [[ "$QUICK" == "true" ]]; then
  echo "[fast_check --quick] Layer-1: Warm incremental analysis + TIA-affected tests (mode=${TIA_MODE})..."
  CHANGED_DART=()
  while IFS= read -r f; do
    [[ -n "$f" && -f "$f" ]] && CHANGED_DART+=("$f")
  done < <({ git diff --name-only "$BASE_REF" 2>/dev/null || true; git ls-files --others --exclude-standard 2>/dev/null || true; } | grep -E '\.dart$' | sort -u || true)

  if [[ "${#CHANGED_DART[@]}" -gt 0 ]]; then
    python3 tool/analyze_daemon.py check "${CHANGED_DART[@]}"
  fi

  if [[ ( "$TIA_MODE" == "selective" || "$TIA_MODE" == "quick_capped" ) && -n "${IMPACTED_TESTS:-}" ]]; then
    if [[ "$TIA_MODE" == "quick_capped" ]]; then
      echo "[fast_check --quick] Capped to closest ${QUICK_CAP} direct-impact tests (full suite runs in Layer-2 without --quick)."
    fi
    # shellcheck disable=SC2086
    python3 tool/run_bundled_tests.py ${NO_PUB_FLAG:+$NO_PUB_FLAG} --concurrency="$CORES" --exclude-tags live $IMPACTED_TESTS
  elif [[ "$TIA_MODE" == "full" && -d test ]]; then
    python3 tool/run_bundled_tests.py ${NO_PUB_FLAG:+$NO_PUB_FLAG} --concurrency="$CORES" --exclude-tags live test
  fi
else
  echo "[fast_check] Layer-2 Pre-PR: Warm full-workspace analysis + CI guards + TIA-affected suites (mode=${TIA_MODE})..."
  if [[ -z "$NO_PUB_FLAG" ]]; then
    flutter pub get && flutter gen-l10n
    NO_PUB_FLAG="--no-pub"
  fi
  python3 tool/analyze_daemon.py check

  TARGETS=()
  [[ -d test/guards ]] && TARGETS+=("test/guards")
  if [[ "$TIA_MODE" == "selective" && -n "${IMPACTED_TESTS:-}" ]]; then
    read -r -a EXTRA <<< "$IMPACTED_TESTS"
    TARGETS+=("${EXTRA[@]}")
  elif [[ "$TIA_MODE" == "full" && -d test ]]; then
    TARGETS=("test")
  fi

  if [[ "${#TARGETS[@]}" -gt 0 ]]; then
    python3 tool/run_bundled_tests.py --no-pub --concurrency="$CORES" --exclude-tags live "${TARGETS[@]}"
  fi
fi
