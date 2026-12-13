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
| [`app-ux-studio`](.agents/skills/app-ux-studio/SKILL.md) | Headless multi-profile UI/PNG audit (`--audit`), interactive 1-story coaching (`--coach`), or autonomous UX loop (`--loop`, `>= 95%`, 0 S4/S3) |
| [`app-external-analyst`](.agents/skills/app-external-analyst/SKILL.md) | Strictly firewalled outside-in product/ASO/monetization/retention teardown (zero access to internal tests or roadmaps) |
| [`app-release-readiness`](.agents/skills/app-release-readiness/SKILL.md) | 7-track Launch & Production Readiness Evaluation, compliance-pack verification, and autonomous remediation loop (`>= 95%`) |
| [`app-store-ship`](.agents/skills/app-store-ship/SKILL.md) | Store metadata, localized screenshots, Fastlane/CI release tags, crash symbolication hotfixes, and `HUMAN_LAUNCH_HANDOFF.md` |

**Active Domain & Compliance Packs:** Load every pack listed under `packs:` in `app_factory.yaml` from `.agents/packs/<pack-name>/PACK.md` before changing domain logic, permissions, AI endpoints, or legal disclosures.

## 7 Non-Negotiable Usability Principles

1. **One clear job per screen (< 3s comprehension):** One unmistakable primary CTA in the thumb zone.
2. **1–2 tap core journeys:** Zero multi-step wizards or redundant confirmation dialogs for core tasks.
3. **Smart defaults & automation:** Remember user context; minimize manual typing.
4. **Progressive disclosure:** Keep the 80% path visible; tuck < 15% power actions under `⋯`.
5. **Zero duplicates & plain human copy:** Never repeat the same metric/action twice on one screen.
6. **Clear status & safe escape:** Live progress/skeletons during waits + instant Undo/Back without data loss.
7. **Thumb ergonomics & accessibility:** `>= 44 dp` touch targets, `>= 8 dp` spacing, WCAG 2.2 AA contrast (Light & Dark), clean reflow up to `2.0x` text scale, and RTL-safe directional layouts.

## 4-Layer Verification Economy & 95/5 Store Boundary

- **Layer 1 — Inner Loop (`2–15 s`):** `bash tool/fast_check.sh --quick` (warm analyzer daemon via `tool/antigravity_warmup.sh` + Fail-First + TIA).
- **Layer 2 — Pre-PR Gate (`15–45 s`):** `bash tool/fast_check.sh` (tier-classified analyze + guards + affected suites).
- **Layer 3 — On-Demand Cloud CI (Antigravity-First):** `ci.yml` & `ui-audit.yml` run via `workflow_dispatch` only (0 Actions minutes on routine PRs; trigger manually for native changes).
- **Layer 4 — Release Shield (`v*` version bump only):** `release.yml` runs full tests, multi-profile UI matrix (`>= 95%`, 0 S4/S3, Light/Dark + RTL + `2.0x`), heavy Android AAB & iOS IPA builds, compliance pack checks, and generated `docs/HUMAN_LAUNCH_HANDOFF.md` for the 5% Apple/Google-mandated human steps.
- **Fast Test Discipline:** Import `package:test/test.dart` (never `flutter_test`) for all pure-Dart domain/guard tests so `run_bundled_tests.py` takes the 0–1 s `dart test` fast path; run `bash tool/fast_check.sh --quick` (capped to closest 12 tests) or targeted `flutter test --no-pub <file>` during editing, and full `bash tool/fast_check.sh` only before PR.
