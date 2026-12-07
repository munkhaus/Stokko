---
name: app-bug-hunter
description: Reproduce-first 6-track real-bug and domain-defect hunter & fix loop. Proves every S1-S3 bug with a failing test before fixing, sweeps the codebase for sibling occurrences, and locks bug classes in CI invariants.
---
# App Bug Hunter (Reproduce-First)

Hunt real production bugs and domain-logic defects—not style nits—across 6 parallel read-only research tracks, proving every confirmed bug with a failing test before touching production code.

## Reference
- 6-Track Playbook: [`references/six-track-playbook.md`](references/six-track-playbook.md)

## Workflow

### 1. Parallel 6-Track Discovery
Dispatch 6 isolated read-only research subagents using [`references/six-track-playbook.md`](references/six-track-playbook.md):
1. **Calculations & Domain Math** (rounding, units, currencies, macros, streaks, timezones)
2. **Persistence, Migrations & Race Conditions** (SQLite/cloud sync, double-tap mutations, backup roundtrip)
3. **Active Domain Pack Rules** (every invariant in `.agents/packs/*/PACK.md`)
4. **Interactive UI-to-DB Flows** (stale state, broken undo, keyboard/focus loss, empty states)
5. **Offline, Network, Auth & Billing Edge Cases** (timeout, expired token, restore purchase, airplane mode)
6. **Native Android/iOS ↔ Dart Contracts** (permissions, deep links, background timers, platform channels)

### 2. Reproduce-First Fix Loop (Mandatory Order)
For each confirmed `S1` (data loss/crash/wrong money or health math), `S2` (broken core flow), or `S3` (edge-case defect):
1. **Write a failing test** that reproduces the exact bug deterministically offline.
2. **Sweep the entire codebase** for sibling occurrences of the same root cause.
3. **Fix the root cause** (prefer centralizing logic in `lib/core/domain/`).
4. **Lock the bug class** permanently in the project's Golden Domain Invariant Matrix test.
5. Verify with `bash tool/fast_check.sh`.

## Output Contract
1. **Confirmed Bugs Table:** ID, Severity (`S1–S3`), `file:line`, Reproducing Test, Siblings Swept, Root Fix.
2. **Rejected Hypotheses:** Briefly list false positives so they are not re-investigated.
3. **Permanent CI Locks Added:** List new invariant tests added.
