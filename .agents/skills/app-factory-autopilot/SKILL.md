---
name: app-factory-autopilot
description: Master end-to-end 0-to-Store orchestrator driving Phase 0 (Market Research + Discovery + 1 human checkpoint) through Phases 1-5 autonomously until all 8 deterministic quality gates in tool/pipeline_gate.py pass.
---
# App Factory Autopilot (Master 0 → Store-Ready Orchestrator)

Drive a consumer app from a single user prompt to a store-ready submission pack across all 6 phases without stopping prematurely—verifying every parameter deterministically via `tool/pipeline_gate.py`.

## End-to-End State Machine

1. **Phase 0 — Research & Anti-Clone Spec (Human Checkpoint #1):**
   - Run `app-market-researcher` → `docs/market_research.md`.
   - Run `app-discovery-and-spec` → lock `docs/product_brief.yaml`, `GLOSSARY.md`, and `app_factory.yaml` (with `>= 2` `differentiation.strategy_pillars`).
   - Build a quick clickable HTML prototype of the core loop so the founder can validate assumptions with **3–5 real users** (`M3` Pre-Code) before writing Flutter code.
   - **Pause ONCE** for a concise user Go/No-Go approval of the app concept, name, and unique wedge before writing app code.
2. **Phase 1 — Brand & Day-0 Scaffold:**
   - Run `app-brand-and-scaffold` (`python3 tool/factory_init.py --config app_factory.yaml --output <dir>`), auto-selecting matching Packs, reusable `packages/kit_*` modules, and `docs/ux/app_ux_profile.md` (App Density Profile + `2–3` Mini-HEART goals + Counter-Metrics).
3. **Phase 2 — Walking Skeleton (`v0.1`):**
   - Run `app-feature-builder` for the 3–5 core stories with pure-Dart domain invariants, offline tests, and `gen-l10n` ARB files.
4. **Phase 3 — Feature Waves, Bug Hunt & UX Polish (`v0.5`):**
   - Build remaining MVP flows, run `app-bug-hunter` (reproduce-first, `0` open S1/S2), and run `app-ux-studio --loop` until UX score `>= ui_audit.min_ux_score` (`95%`) with `0` S4/S3.
5. **Phase 4 — Release Shield, Firewalled AI Leads & Real-User Counter-Metric (`v1.0`):**
   - Run `app-verify-and-audit`, `app-ux-studio --walkthrough` (`E2` Leads + 3 unresolved human uncertainties), strictly firewalled `app-external-analyst` (`>= 80/100`, `0 CLONE_RISK`), and `app-release-readiness` (`>= 95%` solvable readiness, `0` solvable P0).
   - Hand off the **3 Unresolved Human Uncertainties** for `M3` **Guerrilla-5** (`5 × 15 min` real-device check; `>= 80%` unassisted completion, `SEQ >= 5.5/7`) in `HUMAN_LAUNCH_HANDOFF.md`.
6. **Phase 5 — Store Submission Pack & Human Handoff:**
   - Run `app-store-ship` to generate metadata, legal HTML, and `docs/HUMAN_LAUNCH_HANDOFF.md` (including the `M3` Guerrilla-5 tasks and `M4` Mini-HEART post-launch check).
   - Evaluate all 8 gates deterministically:
     ```bash
     python3 tool/pipeline_gate.py --state docs/release/pipeline_state.json
     ```
   - **Do NOT declare done** until `pipeline_gate.py` returns `READY_FOR_HUMAN_HANDOFF` (exit code `0`).

## Output Contract
1. **8-Gate Status Table** from `tool/pipeline_gate.py` (`PASS`/`FAIL` per gate).
2. **Repository & Build Verification Summary** (tests, UX score, external analyst score, readiness %).
3. **Final 5% Human Handoff Link:** `docs/HUMAN_LAUNCH_HANDOFF.md`.
