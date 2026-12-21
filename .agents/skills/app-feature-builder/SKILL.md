---
name: app-feature-builder
description: End-to-end implementation of user stories and GitHub issues across v0.1 Walking Skeleton, v0.5 Beta Polish, and v1.0 Store-Ready stages, including gen-l10n ARB localization and mobile UX craft.
---
# App Feature Builder (Phase 2–3)

Implement scoped vertical slices in `lib/features/<feature>/` with offline tests, `gen-l10n` localization, and consumer-grade mobile interaction craft.

## Inputs
- Target User Story (`US-XX`) or GitHub Issue (`#N`).
- `app_factory.yaml` + active Domain/Compliance Packs (`.agents/packs/*/PACK.md`).
- Consolidated UX Framework v2.0: [`docs/ux/01_principles.md`](../../../docs/ux/01_principles.md), [`docs/ux/02_design_spec_and_guardrails.md`](../../../docs/ux/02_design_spec_and_guardrails.md), and [`references/ux-craft-playbook.md`](references/ux-craft-playbook.md).

## Workflow

### 1. Stage-Aware Scoping
- **`v0.1_walking_skeleton`:** Build the 3–5 core stories end-to-end with real persistence and 1–2 locales. Defer secondary polish.
- **`v0.5_beta_polish`:** Add secondary flows, empty/error/offline states, skeleton loaders, haptic vocabulary, and micro-animations.
- **`v1.0_store_ready`:** Expand all target locales in `lib/l10n/*.arb`, polish edge cases, and lock full Release Shield coverage.

### 2. Implementation Rules
1. Create a short-lived feature branch (`feat/<id>-<slug>` or `fix/<id>-<slug>`).
2. Put pure business rules in `lib/core/domain/` (zero Flutter/SQLite imports) and write deterministic unit tests for every invariant declared in active packs.
3. Keep screens thin; reuse canonical components in `lib/shared/widgets/` (`AppSectionHeader`, `AppBottomSheetShell`, `AppPrimaryButton`) and apply [`references/ux-craft-playbook.md`](references/ux-craft-playbook.md).
4. Add every user-facing string to `lib/l10n/app_<default>.arb` and sync all locales in `app_factory.yaml`, respecting `GLOSSARY.md` terms. Run `flutter gen-l10n`.
5. Write offline widget tests covering `360x800` compact viewport, `2.0x` text scale, and Light/Dark themes.
6. **3-Second User Test (Anti-Tech-Hype):** Before introducing heavy dependencies or on-device models (e.g. multi-GB LLMs), verify whether it improves the user's first 3 seconds of comprehension or adds download friction/latency. Prefer fast deterministic on-device engines unless generative text is strictly required.
7. **External Feed Encoding Hygiene:** Always decode external RSS/XML/HTML/CSV HTTP responses using `utf8.decode(resp.bodyBytes, allowMalformed: true)` (never raw `resp.body`, which defaults to Latin-1 when `charset=utf-8` is omitted) and unescape decimal, hex, and named HTML entities.
8. **Test-Safe Native Bridges:** Every `MethodChannel` / widget / native platform bridge MUST catch `MissingPluginException`, `PlatformException`, and `FlutterError` (uninitialized binding) so pure-Dart unit tests never break.

### 3. Fast Local Verification
- Inner loop (`5–15 s`): `bash tool/fast_check.sh --quick`
- Pre-PR gate (`25–45 s`): `bash tool/fast_check.sh`
- For UI changes: run a targeted 1-story check via `app-ux-studio` (`--audit`).

## Output Contract
1. **Branch & Changed Files** (grouped by `domain/`, `features/`, `l10n/`, `test/`).
2. **Domain Invariants & Tests Added** (pass/fail summary).
3. **Localization & UX Craft Check** (`gen-l10n` status, `360x800` + `2.0x` status).
4. **PR Link / Readiness for Review.**
