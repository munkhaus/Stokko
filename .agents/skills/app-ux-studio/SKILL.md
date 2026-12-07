---
name: app-ux-studio
description: Unified headless UI/flow/graphics audit (--audit), interactive 1-story UX coaching (--coach), and autonomous self-modifying UX improvement loop (--loop, >=95%, 0 S4/S3) across Light/Dark, 2.0x text scale, and RTL profiles.
---
# App UX Studio (Audit · Coach · Autonomous Loop)

Evaluate and polish consumer-grade UI, user flows, layout, and accessibility against [`docs/ux/usability_rubric.md`](../../../docs/ux/usability_rubric.md) using real headless PNG renders and deterministic UX scoring.

## Operating Modes

| Mode | When to Use | Flow |
| :--- | :--- | :--- |
| **`--audit`** | Verify a PR or screen change | Run scoped headless UI audit → inspect rendered PNGs + `ux_scorecard.json` → report S1–S4 findings. |
| **`--coach`** | Human-in-the-loop polish on 1 User Story (`US-XX`) | Audit 1 story → present plain-language grades + ranked Option A/B proposals → implement chosen option → show Before\|After PNG diff → run full Release Shield. |
| **`--loop`** | Autonomous UX convergence before beta/release | Iterate up to **5 waves** (hard circuit breaker) fixing S4/S3 then S2/S1 issues, verifying Before\|After pixel & metric diffs each wave until **UX Score >= `ui_audit.min_ux_score` (default 95%) with 0 S4/S3 findings**. |

## Verification Matrix (From `app_factory.yaml`)
Always cover all configured `ui_audit.profiles` (Light & Dark theme, `360x800` compact viewport, `2.0x` text scale, and RTL if `l10n.rtl_locales` is non-empty):
1. Run headless UI audit and score with `dart run tool/score_ux_audit.dart`.
2. Visually inspect captured PNGs for visual hierarchy, spacing, clipped text, overlapping controls, contrast, and cognitive load.
3. For every visual change, generate Before\|After comparison metrics and ensure zero regressions across unrelated flows.

## Output Contract
1. **UX Scorecard Summary:** Overall score (`0–100%`), S4/S3/S2/S1 counts, and delta vs. baseline.
2. **Visual & Flow Findings:** Grouped by Nielsen severity (`S4` Blocker → `S1` Cosmetic) with screen/profile evidence.
3. **Changes Applied & Verification:** List of modified screens/widgets and Release Shield pass/fail status.
