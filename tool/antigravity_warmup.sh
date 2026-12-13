#!/usr/bin/env bash
# One-command Antigravity Remote session warmup.
#
# Prepares a fresh cloud devbox in seconds:
#   1. Ensures Flutter SDK is on PATH (sources tool/setup_remote_flutter.sh if needed)
#   2. Ensures .dart_tool/package_config.json (and gen-l10n) is fresh without redundant pub get
#   3. Pre-warms the resident Dart Analysis Server (tool/analyze_daemon.py) so analyze drops to ~0.13s
#   4. Runs sub-second static guards to confirm a green baseline
#
# Usage:
#   bash tool/antigravity_warmup.sh
#   bash tool/antigravity_warmup.sh --no-daemon

set -euo pipefail

NO_DAEMON=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-daemon) NO_DAEMON=1; shift ;;
    -h|--help)
      echo "Usage: bash tool/antigravity_warmup.sh [--no-daemon]"
      exit 0
      ;;
    *)
      echo "[warmup] Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "$REPO_ROOT"

T0=$(date +%s)
REPO_NAME="$(basename "$REPO_ROOT")"
echo "============================================================"
echo "[warmup] Warming up Antigravity Remote workspace: ${REPO_NAME}"
echo "============================================================"

if [ -f "pubspec.yaml" ]; then
  if ! command -v flutter >/dev/null 2>&1; then
    if [ -f "${SCRIPT_DIR}/setup_remote_flutter.sh" ]; then
      echo "[warmup] Flutter not in PATH — sourcing tool/setup_remote_flutter.sh..."
      # shellcheck source=/dev/null
      source "${SCRIPT_DIR}/setup_remote_flutter.sh"
    else
      echo "[warmup] WARNING: flutter not found on PATH." >&2
    fi
  fi

  if command -v flutter >/dev/null 2>&1; then
    NEED_PUB=0
    if [ ! -f ".dart_tool/package_config.json" ] || [ "pubspec.yaml" -nt ".dart_tool/package_config.json" ]; then
      NEED_PUB=1
    elif [ -f "pubspec.lock" ] && [ "pubspec.lock" -nt ".dart_tool/package_config.json" ]; then
      NEED_PUB=1
    fi

    if [ "$NEED_PUB" -eq 1 ]; then
      echo "[warmup] Refreshing Dart packages (flutter pub get)..."
      flutter pub get --offline >/dev/null 2>&1 || flutter pub get
    else
      echo "[warmup] ✅ .dart_tool/package_config.json is already fresh."
    fi

    if [ -f "l10n.yaml" ] && [ ! -d ".dart_tool/flutter_gen/gen_l10n" ]; then
      echo "[warmup] Generating l10n bindings (flutter gen-l10n)..."
      flutter gen-l10n >/dev/null 2>&1 || true
    fi

    if [ "$NO_DAEMON" -eq 0 ] && [ -f "${SCRIPT_DIR}/analyze_daemon.py" ]; then
      echo "[warmup] Pre-warming Dart Analyzer Daemon..."
      python3 "${SCRIPT_DIR}/analyze_daemon.py" warm || true
    fi
  fi

  if [ -f "${SCRIPT_DIR}/fast_static_guards.py" ]; then
    python3 "${SCRIPT_DIR}/fast_static_guards.py"
  elif [ -f "${SCRIPT_DIR}/dart_static_guards.py" ] && [ -f "app_factory.yaml" ]; then
    python3 "${SCRIPT_DIR}/dart_static_guards.py" --config app_factory.yaml
  fi
elif [ -f "${SCRIPT_DIR}/validate_factory_config.py" ]; then
  python3 "${SCRIPT_DIR}/validate_factory_config.py" --all-examples
fi

T1=$(date +%s)
echo "============================================================"
echo "[warmup] ✅ ${REPO_NAME} ready in $((T1 - T0))s! Use 'bash tool/fast_check.sh --quick' while coding."
echo "============================================================"
