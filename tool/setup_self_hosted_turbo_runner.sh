#!/usr/bin/env bash
# Turnkey Self-Hosted "Turbo Runner" manager (0 GitHub Actions billing minutes + warm local caches).
#
# All workflows default safely to `ubuntu-latest` when `vars.USE_TURBO_RUNNER` is unset or `false`.
# Enabling Turbo Runner routes CI & UI-Audit jobs to your local Mac/Linux self-hosted runner
# with warm pub-cache, warm Gradle/Flutter SDK, and zero monthly GitHub Actions quota usage.
#
# Usage:
#   bash tool/setup_self_hosted_turbo_runner.sh --status
#   bash tool/setup_self_hosted_turbo_runner.sh --install [target_dir]
#   bash tool/setup_self_hosted_turbo_runner.sh --enable
#   bash tool/setup_self_hosted_turbo_runner.sh --disable

set -euo pipefail

ACTION=""
RUNNER_DIR=""
REPO_SLUG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --status|--enable|--disable)
      ACTION="${1#--}"
      shift
      ;;
    --install)
      ACTION="install"
      if [[ $# -ge 2 && "$2" != --* ]]; then
        RUNNER_DIR="$2"
        shift 2
      else
        shift
      fi
      ;;
    --repo|-R)
      REPO_SLUG="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '2,13p' "$0"
      exit 0
      ;;
    *)
      echo "[turbo-runner] Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [[ -z "$ACTION" ]]; then
  ACTION="status"
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "[turbo-runner] ERROR: GitHub CLI ('gh') is required." >&2
  exit 1
fi

if [[ -z "$REPO_SLUG" ]]; then
  REPO_SLUG="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
fi

REPO_NAME="${REPO_SLUG##*/}"

case "$ACTION" in
  status)
    CURRENT_VAR="$(gh variable list -R "$REPO_SLUG" --json name,value --jq '.[] | select(.name=="USE_TURBO_RUNNER") | .value' || true)"
    echo "============================================================"
    echo "[turbo-runner] Repository:       ${REPO_SLUG}"
    echo "[turbo-runner] USE_TURBO_RUNNER: ${CURRENT_VAR:-false (default ubuntu-latest)}"
    echo "[turbo-runner] Registered runners:"
    gh api "repos/${REPO_SLUG}/actions/runners" --jq '.runners[] | "  - \(.name) [\(.os)] status=\(.status) busy=\(.busy)"' || true
    echo "============================================================"
    ;;

  enable)
    gh variable set USE_TURBO_RUNNER -R "$REPO_SLUG" --body "true"
    echo "[turbo-runner] ✅ Enabled USE_TURBO_RUNNER=true on ${REPO_SLUG} (jobs now route to 'self-hosted')."
    ;;

  disable)
    gh variable set USE_TURBO_RUNNER -R "$REPO_SLUG" --body "false"
    echo "[turbo-runner] ✅ Disabled USE_TURBO_RUNNER=false on ${REPO_SLUG} (jobs now route to 'ubuntu-latest')."
    ;;

  install)
    if [[ -z "$RUNNER_DIR" ]]; then
      RUNNER_DIR="${HOME}/actions-runner-${REPO_NAME}"
    fi

    OS_UNAME="$(uname -s)"
    ARCH_UNAME="$(uname -m)"
    case "$OS_UNAME" in
      Darwin) RUNNER_OS="osx" ;;
      Linux)  RUNNER_OS="linux" ;;
      *)
        echo "[turbo-runner] Unsupported OS: ${OS_UNAME}" >&2
        exit 1
        ;;
    esac
    case "$ARCH_UNAME" in
      arm64|aarch64) RUNNER_ARCH="arm64" ;;
      x86_64|amd64)  RUNNER_ARCH="x64" ;;
      *)
        echo "[turbo-runner] Unsupported CPU architecture: ${ARCH_UNAME}" >&2
        exit 1
        ;;
    esac

    LATEST_TAG="$(gh api repos/actions/runner/releases/latest --jq .tag_name)"
    VER="${LATEST_TAG#v}"
    TARBALL="actions-runner-${RUNNER_OS}-${RUNNER_ARCH}-${VER}.tar.gz"
    DOWNLOAD_URL="https://github.com/actions/runner/releases/download/${LATEST_TAG}/${TARBALL}"

    mkdir -p "$RUNNER_DIR"
    echo "[turbo-runner] Downloading official GitHub Actions runner ${LATEST_TAG} (${RUNNER_OS}-${RUNNER_ARCH}) into ${RUNNER_DIR}..."
    curl -fsSL "$DOWNLOAD_URL" -o "${RUNNER_DIR}/${TARBALL}"
    tar -xzf "${RUNNER_DIR}/${TARBALL}" -C "$RUNNER_DIR"
    rm -f "${RUNNER_DIR}/${TARBALL}"

    REG_TOKEN="$(gh api -X POST "repos/${REPO_SLUG}/actions/runners/registration-token" --jq .token)"
    HOST_SHORT="$(hostname -s 2>/dev/null || hostname)"
    (
      cd "$RUNNER_DIR"
      ./config.sh \
        --url "https://github.com/${REPO_SLUG}" \
        --token "$REG_TOKEN" \
        --name "turbo-${REPO_NAME}-${HOST_SHORT}" \
        --labels "self-hosted,turbo" \
        --work "_work" \
        --unattended \
        --replace
    )
    unset REG_TOKEN

    echo ""
    echo "[turbo-runner] ✅ Runner configured in ${RUNNER_DIR}!"
    echo "[turbo-runner] Start background service & activate Turbo routing:"
    echo "  (cd \"${RUNNER_DIR}\" && ./svc.sh install && ./svc.sh start)"
    echo "  bash tool/setup_self_hosted_turbo_runner.sh --enable -R \"${REPO_SLUG}\""
    ;;
esac
