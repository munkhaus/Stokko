---
name: app-ux-studio
description: Unified headless UI/flow/graphics audit (--audit), 1-story UX coaching (--coach), autonomous UX loop (--loop, >=95%, 0 S4/S3), and 4-profile Think-Aloud + Blind-Find walkthrough (--walkthrough, E2 Leads) across Light/Dark, 2.0x text scale, and RTL profiles.
---
# App UX Studio (Audit · Coach · Autonomous Loop · Walkthrough Leads)

Evaluate and polish consumer-grade UI, user flows, layout, and accessibility against the Consolidated UX Framework v2.0 ([`01_principles.md`](../../../docs/ux/01_principles.md), [`02_design_spec_and_guardrails.md`](../../../docs/ux/02_design_spec_and_guardrails.md), [`03_evaluation_playbook.md`](../../../docs/ux/03_evaluation_playbook.md), [`usability_rubric.md`](../../../docs/ux/usability_rubric.md)) using real headless PNG renders and deterministic UX scoring.

## Operating Modes

| Mode | Evidence | When to Use | Flow |
| :--- | :---: | :--- | :--- |
| **`--audit`** | `E1` (Tech) | Verify a PR or screen change | Run scoped headless UI audit → inspect rendered PNGs + `ux_scorecard.json` → report S1–S4 findings. |
| **`--coach`** | `E2` | Human-in-the-loop polish on 1 User Story (`US-XX`) | Audit 1 story → present plain-language grades + ranked Option A/B proposals → implement chosen option → show Before\|After PNG diff → run full Release Shield. |
| **`--loop`** | `E1` (Tech) | Autonomous UX convergence before beta/release | Iterate up to **5 waves** (hard circuit breaker) fixing S4/S3 then S2/S1 issues, verifying Before\|After pixel & metric diffs each wave until **UX Score >= `ui_audit.min_ux_score` (default 95%) with 0 S4/S3 findings**. |
| **`--walkthrough`** | `E2` (Lead) | Fresh-eyes cognitive check before release | Run 4-Profile First-Time Think-Aloud + Blind-Find (Novice Light, Busy Everyday Dark, Secondary/Power, Finance/Advanced; `< 9.0/10` ceiling on hidden menus/no-ops/unlabeled icons). **Never final proof:** `0`-finding sign-offs are forbidden — always emit **3 Unresolved Human Uncertainties** for `M3` (*Guerrilla-5*). |

## Pre-Code Journey Blueprint & Spatial/MECE Audit (Before Multi-Screen or Toolbar Edits)
A `100/100` automated UI audit catches layout/contrast defects, not spatial disconnection, "Menu-Medusa" dropdowns, or broken mode transitions. Before rewriting an entry, list/collection, or core journey:
1. **Check Density Profile & 18 Negative Guardrails:** Respect the app's declared profile (`Editorial` / `Dense Utility` / `Habit`) in `docs/ux/app_ux_profile.md` and Guardrails `#1–#18` in [`02_design_spec_and_guardrails.md`](../../../docs/ux/02_design_spec_and_guardrails.md).
2. **Spatial Proximity & 4-Question MECE Separation:** Place list/grid controls **sticky directly above the items they govern** (never stranded in `AppBar` above a Hero card `> 150 dp` away). Separate (1) *Scope/Folder*, (2) *Display/Sort/Filter (`0` DB mutation)*, (3) *Unified Share & Export hub*, and (4) *Select/Mutate mode*.
3. **State-Transition Continuity (*"I tapped Select — now what?"*):** Trace `Browse ↔ Select`, `Browse ↔ Search`, and `Modal Open ↔ Cancel`: require `0.0 px` vertical jump, show the persistent selection bottom bar immediately at `0 selected` (positive brand checkmarks — never alarm-red), stay in `Select` when deselecting to `0`, and preserve selection on modal cancel.
4. Present a comparative layout table + Before/After flow diagram + clickable HTML preview (testable with 3–5 real users in `M3`) and lock trade-offs before editing production code.

## Verification Matrix & Anti-Pill-Wall Self-Critique (From `app_factory.yaml`)
Always cover all configured `ui_audit.profiles` (Light & Dark theme, `360x800` compact viewport, `2.0x` text scale, and RTL if `l10n.rtl_locales` is non-empty):
1. Run headless UI audit and score with `dart run tool/score_ux_audit.dart` (or `python3 tool/score_ux_audit.py`).
2. **Anti-Pill-Wall & First-Content-Row Check:** Never stack `2+` rows of outlined pill buttons above content at `1.0x` scale. Use **at most 1 outlined anchor pill** (active scope/folder on the left) + **borderless controls** on the right, inline in-place search (`0 px` jump), and zero duplicate active-filter rows repeating the scope pill. Constrain single-row toolbar buttons via `LayoutBuilder` + `ConstrainedBox(maxWidth: >= touchMinSize)` for `360px` long locales.
3. **Zero White-on-White Controls:** Explicitly verify `ActionChip`, `ChoiceChip`, `FilledButton`, `OutlinedButton`, and `TextButton` in BOTH Light and Dark themes (unselected and selected).
4. For every visible UI change (`screens/`, `widgets/`, `theme/`), generate side-by-side Before\|After PNGs via `python3 tool/compare_ui_audit.py <before_dir> <after_dir> --out <diff_dir> --fail-on-regression`, verify zero regressions, and embed the diff PNG in a chat artifact without calling `view_file` on the image unless debugging a failure (0 vision tokens).

## Output Contract
Format results per [`docs/ux/03_evaluation_playbook.md`](../../../docs/ux/03_evaluation_playbook.md) (`R1–R6` + `E1–E3`):
1. **4-Lens Scorecard & Counter-Metric:** Automated UX score (`0–100%`, `S4–S1`, delta vs. baseline) paired with `M3` Guerrilla-5 / human counter-metric status.
2. **Findings Split by Evidence (`E1/E2/E3`), Severity (`S4–S1`), Scale & Root Cause:** Cite Guardrail `#1–#18` and concrete screen/profile evidence.
3. **Ratchet & Changes Applied:** Modified screens/widgets, Release Shield status, and whether recurring issues were locked into `G1` CI guards.
4. **3 Unresolved Human Uncertainties (Anti-Goodhart):** Concrete tasks handed directly to `M3` (*Guerrilla-5*).
