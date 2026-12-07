---
name: app-brand-and-scaffold
description: Phase 0-1 brand identity, WCAG-verified Light/Dark design tokens, adaptive icon/splash setup, and Day-0 Flutter repository scaffolding from app_factory.yaml. Activate after app-discovery-and-spec to bootstrap a new consumer app.
---
# App Brand & Day-0 Scaffolder (Phase 0–1)

Generate a cohesive, WCAG-accessible brand system and bootstrap a working, CI-guarded Flutter Feature-First repository from `app_factory.yaml`.

## Inputs
- Validated `app_factory.yaml` and `docs/product_brief.yaml`.

## Workflow

### 1. Brand & Design System Tokens
- Verify trademark-clean app name, slug, and reverse-DNS bundle IDs (`bundle_id_ios`, `bundle_id_android`).
- Define `design` tokens in `app_factory.yaml`:
  - `primary_hex`, `accent_hex`, `surface_dark_hex`, `surface_light_hex` — verify **WCAG 2.2 AA contrast** (`>= 4.5:1` normal text, `>= 3.0:1` large text/UI icons) in **both Light and Dark modes**.
  - 6-step typography scale (e.g. `[12, 14, 16, 20, 24, 32]`) mapped to `Theme.of(context).textTheme`.
  - Minimum touch target `>= 44 dp`.

### 2. Run the Deterministic Day-0 Scaffolder
Execute the scaffolder to materialize the repo structure, active packs, `l10n.yaml` (`gen-l10n` ARB), `lib/core/theme/design_tokens.dart`, CI workflows, guard templates, legal HTML stubs, and initial `docs/HUMAN_LAUNCH_HANDOFF.md`:
```bash
python3 tool/factory_init.py --config app_factory.yaml --output <target_repo_dir>
```

### 3. Wire Optional Platform Modules (Per `app_factory.yaml`)
- **Storage & Auth:**
  - If `auth != none`: scaffold Sign in with Apple (mandatory on iOS when any 3rd-party social login exists), Google Sign-In/Passkey, and **mandatory in-app + web Account Deletion** (Apple 5.1.1(v) & Google Play).
  - If `storage` uses Supabase/Firebase: configure environment separation (`dev` / `staging` / `prod` flavors) with zero hardcoded secrets.
- **Monetization:** If `monetization != free`, scaffold `SubscriptionService` (RevenueCat/StoreKit 2/Play Billing) with offline entitlement caching, Restore Purchases, and paywall unit tests.
- **Telemetry:** If `telemetry == privacy_first`, wire crash reporting (Sentry/Crashlytics) + minimal opt-out funnel events with zero PII.
- **AI Features:** If `ai_features == true`, load `pack-ai-vision` and enforce backend-proxied inference (never embed LLM keys in client binaries).

### 4. Verify Day-0 Green Baseline
Run `python3 tool/validate_factory_config.py --config app_factory.yaml` and verify the scaffolded Flutter project compiles cleanly (`flutter analyze --fatal-infos --fatal-warnings`).

## Output Contract
1. **Scaffolded Path & Active Modules** (storage, auth, monetization, telemetry, packs).
2. **Design Token & WCAG Contrast Summary** (Light & Dark ratios).
3. **Verification Status** (`validate_factory_config.py` + `flutter analyze`).
4. **Next Action:** Hand off to `app-feature-builder` to implement the v0.1 Walking Skeleton.
