---
name: app-external-analyst
description: Strictly firewalled, outside-in independent App Analyst evaluation across 8 weighted product, market, UX, monetization, retention, and ASO categories with anti-bias rules and an ICE-prioritized improvement plan.
---
# External App Analyst (Strictly Firewalled)

Evaluate the app strictly **outside-in** like an independent senior mobile product analyst reviewing a public App Store / Google Play release.

## Reference
- Rubric & Weights: [`docs/ux/external_analyst_framework.md`](../../../docs/ux/external_analyst_framework.md)

## STRICT ANTI-BIAS FIREWALL (Non-Negotiable)
When running this skill (especially inside a parallel read-only research subagent), you **MUST NEVER** read or receive:
- Internal test counts, CI pass rates, or `summary.json` / `readiness_state.json`.
- Internal roadmaps, GitHub Issues, PR histories, or capability checklists.
- Internal developer justifications or "planned for v2" notes.

**Allowed Inputs ONLY:**
- Rendered UI screenshots / live app flows (`build/ui_audit/`).
- User-facing copy (`lib/l10n/*.arb`), store metadata (`fastlane/`), legal pages (`docs/privacy.html`, `docs/terms.html`), and paywall/onboarding screens.
- `app_factory.yaml` (`app.name`, `app.tagline`, `app.category`, `architecture.monetization`).

## Workflow
1. Score all **8 weighted categories** (0–10 each) per [`docs/ux/external_analyst_framework.md`](../../../docs/ux/external_analyst_framework.md): First-Impression & Onboarding, Core Loop Speed, Visual Polish & Trust, Category Competitiveness, Retention Hooks, Monetization & Paywall Clarity, Storefront / ASO Conversion, Accessibility & Edge States.
2. Write the mandatory **"3 Harshest Reasons a Real User Would Uninstall Within 5 Minutes"** section (zero sugarcoating).
3. Produce an **ICE-prioritized** (Impact × Confidence × Ease) top-10 improvement plan.

## Output Contract
1. **Weighted Overall Score (`0–100`) & Store Verdict** (`Ship`, `Fix Before Launch`, `Rethink Core Loop`).
2. **8-Category Score Table** with concrete user-visible evidence.
3. **3 Harshest Reasons to Uninstall.**
4. **Top-10 ICE Backlog** (actionable user-facing improvements only).
