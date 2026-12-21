# Consumer App Factory — Agent Instructions

> **Source of Truth:** Read [`app_factory.yaml`](app_factory.yaml) before executing domain, UI, l10n, compliance, or release tasks. Never hardcode app names, bundle IDs, account IDs, or domain assumptions outside `app_factory.yaml` and active packs.

## Core Engineering & Git Discipline

- **Branch & PR Hygiene:** Never push directly to `main`. Create short-lived branches (`feat/<id>-<slug>`, `fix/<id>-<slug>`), pass local gates, and open PRs. Never commit secrets, `.env`, `*.jks`, `*.p8`, `android/key.properties`, or `ios/Podfile.lock`.
- **High-Risk Holdback:** PRs touching protected paths declared in `app_factory.yaml` (`ci.high_risk_paths`) are held with `risk:high` for human review and never auto-merged.
- **Architecture (Feature-First Flutter):**
  - `lib/core/` — Config, `theme/design_tokens.dart`, pure-Dart `domain/` (zero Flutter/DB imports), `data/`, cross-feature `services/`.
  - `lib/shared/widgets/` — Canonical reusable UI primitives (`AppSectionHeader`, `AppBottomSheetShell`, `AppPrimaryButton`, etc.).
  - `lib/features/<feature>/` — Self-contained vertical slices (`models/`, `services/`, `screens/`, `widgets/`).
- **Localization:** Standard Flutter `gen-l10n` (ICU `.arb` in `lib/l10n/`) for all languages listed in `app_factory.yaml` (`l10n.locales`). Enforce domain terms via root `GLOSSARY.md`.

## Skill Router (`.agents/skills/`) — Activate on Turn 1

| Skill | When to Activate |
| :--- | :--- |
| [`app-factory-autopilot`](.agents/skills/app-factory-autopilot/SKILL.md) | **Master 0→Store orchestrator:** runs Phases 0–5 end-to-end until all 8 gates in `tool/pipeline_gate.py` pass |
| [`app-market-researcher`](.agents/skills/app-market-researcher/SKILL.md) | Phase 0 market, 1–2★ review mining, pricing gap, API/unit-economics & regulatory research before discovery |
| [`app-discovery-and-spec`](.agents/skills/app-discovery-and-spec/SKILL.md) | New app idea (0→1), Anti-Clone Gate, MVP cutline, `product_brief.yaml`, `GLOSSARY.md`, or 3-gate ADRs |
| [`app-brand-and-scaffold`](.agents/skills/app-brand-and-scaffold/SKILL.md) | Brand identity, WCAG Light/Dark design tokens, icon/splash, Day-0 Flutter scaffold, auth/storage/monetization wiring |
| [`app-feature-builder`](.agents/skills/app-feature-builder/SKILL.md) | Implementing stories/issues (`v0.1` Walking Skeleton → `v1.0`), `gen-l10n` ARB sync, and mobile UX craft |
| [`app-verify-and-audit`](.agents/skills/app-verify-and-audit/SKILL.md) | Single front-door for ALL analyses, health checks, PR code reviews, and All-in-One reports (`tool/run_analyses.py`) |
| [`app-bug-hunter`](.agents/skills/app-bug-hunter/SKILL.md) | Reproduce-first 6-track real-bug & domain-defect hunt, sibling sweep, root fix, and permanent CI invariant locking |
| [`app-ux-studio`](.agents/skills/app-ux-studio/SKILL.md) | Headless UI/PNG audit (`--audit`), coaching (`--coach`), UX loop (`--loop`, `>= 95%`), or 4-profile Blind-Find leads (`--walkthrough`) |
| [`app-blackbox-tester`](.agents/skills/app-blackbox-tester/SKILL.md) | Firewalled machine-driven black-box E2E & AI end-user testing via Maestro + Flutter Semantics (`Explore -> Lock` into deterministic YAML flows) |
| [`app-external-analyst`](.agents/skills/app-external-analyst/SKILL.md) | Strictly firewalled outside-in product/ASO/monetization/retention teardown (zero access to internal tests or roadmaps) |
| [`app-release-readiness`](.agents/skills/app-release-readiness/SKILL.md) | 7-track Launch & Production Readiness Evaluation, compliance-pack verification, and autonomous remediation loop (`>= 95%`) |
| [`app-store-ship`](.agents/skills/app-store-ship/SKILL.md) | Store metadata, localized screenshots, Fastlane/CI release tags, crash symbolication hotfixes, and `HUMAN_LAUNCH_HANDOFF.md` |

**Active Domain & Compliance Packs:** Load every pack listed under `packs:` in `app_factory.yaml` from `.agents/packs/<pack-name>/PACK.md` before changing domain logic, permissions, AI endpoints, or legal disclosures.

## Consolidated UX Framework v2.0 (3 SSoT Docs)

- **Layer 1 — Principles ([`01_principles.md`](docs/ux/01_principles.md)):** (1) 1 clear job `< 3s`, (2) `1–2` tap core loops, (3) smart defaults, (4) progressive disclosure in context (`0` top-bar drawers), (5) zero duplicates & plain human copy, (6) clear status & safe escape (`5s` Undo / `PopScope`), (7) thumb ergonomics (`>= 44 dp`, `>= 8 dp`, WCAG 2.2 AA, `2.0x`, RTL), plus Spatial Proximity, Perspectives-as-Filters, and Anti-Clone.
- **Layer 2 — Spec & 18 Negative Guardrails ([`02_design_spec_and_guardrails.md`](docs/ux/02_design_spec_and_guardrails.md)):** Locked tokens (`{12,13,15,18,20,32}`, Obsidian Graphite `#0E1014`, `52 dp` CTA, `28 dp` sheets), density profiles (`Editorial` / `Dense Utility` / `Habit`), `K1–K3`/`B1–B3`, 4-Question MECE, and 18 `G1–G3` guardrails.
- **Layer 3 — Evaluation ([`03_evaluation_playbook.md`](docs/ux/03_evaluation_playbook.md)):** `M1` Automated (`>= 95%`, `0` S4/S3), `M2` AI Leads (`E2` only, 3 human uncertainties required), `M3` **Guerrilla-5** (`5 × 15 min` real users, `SEQ >= 5.5/7`), `M4` **Mini-HEART** + Counter-Metrics.

## 4-Layer Verification Economy & 95/5 Store Boundary

- **L1 Inner Loop (`2–15s`):** `bash tool/fast_check.sh --quick` (warm daemon + Fail-First + TIA; pure-Dart guards use `package:test/test.dart` for `0–1s` runs).
- **L2 Pre-PR (`15–45s`):** `bash tool/fast_check.sh` (analyze + guards + affected suites).
- **L3 Cloud CI:** `ci.yml` & `ui-audit.yml` are `workflow_dispatch` only (0 Actions minutes on routine PRs).
- **L4 Release Shield (`v*`):** `release.yml` runs full tests, multi-profile UI matrix (`>= 95%`, `0` S4/S3), AAB/IPA builds, compliance checks, and `docs/HUMAN_LAUNCH_HANDOFF.md` (5% human store steps + Guerrilla-5).
- **UI Preview (0 vision tokens):** On UI edits (`screens/`, `widgets/`, `theme/`), capture before/after PNGs, run `python3 tool/compare_ui_audit.py <before> <after> --out <diff>`, and embed the side-by-side PNG without `view_file`.
