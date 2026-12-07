#!/usr/bin/env bash
# Deterministic file-level modulo test sharding for Flutter CI.
# Usage: bash tool/run_test_shard.sh <shard_index_1_based> <total_shards>
set -euo pipefail

SHARD_INDEX="${1:?Usage: run_test_shard.sh <index> <total>}"
TOTAL_SHARDS="${2:?Usage: run_test_shard.sh <index> <total>}"

mapfile -t ALL_TESTS < <(find test -name '*_test.dart' ! -path 'test/benchmarks/*' ! -path 'test/ui_audit/*' | sort)

SELECTED=()
for i in "${!ALL_TESTS[@]}"; do
  if (( (i % TOTAL_SHARDS) + 1 == SHARD_INDEX )); then
    SELECTED+=("${ALL_TESTS[$i]}")
  fi
done

if [[ "${#SELECTED[@]}" -eq 0 ]]; then
  echo "[shard $SHARD_INDEX/$TOTAL_SHARDS] No tests assigned."
  exit 0
fi

echo "[shard $SHARD_INDEX/$TOTAL_SHARDS] Running ${#SELECTED[@]} test files..."
flutter test --exclude-tags live "${SELECTED[@]}"
