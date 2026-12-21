---
name: app-external-analyst
description: Strictly firewalled, outside-in independent App Analyst evaluation across 8 weighted product, market, UX, monetization, retention, and ASO categories with anti-bias rules and an ICE-prioritized improvement plan.
---
# External App Analyst (Strictly Firewalled)

Evaluate the app strictly **outside-in** like an independent senior mobile product analyst reviewing a public App Store / Google Play release.

## Reference
- Rubric, Evidence Tiers & Weights: [`docs/ux/external_analyst_framework.md`](../../../docs/ux/external_analyst_framework.md) · [`docs/ux/03_evaluation_playbook.md`](../../../docs/ux/03_evaluation_playbook.md)

## STRICT ANTI-BIAS FIREWALL (Non-Negotiable)
When running this skill (especially inside a parallel read-only research subagent), you **MUST NEVER** read or receive:
- Internal test counts, CI pass rates, or `summary.json` / `readiness_state.json`.
- Internal roadmaps, GitHub Issues, PR histories, or capability checklists.
- Internal developer justifications or "planned for v2" notes.

**Allowed Inputs ONLY:**
- Rendered UI screenshots / live app flows (`build/ui_audit/`).
- User-facing copy (`lib/l10n/*.arb`), store metadata (`fastlane/`), legal pages (`docs/privacy.html`, `docs/terms.html`), and paywall/onboarding screens.
- `app_factory.yaml` (`app.name`, `app.tagline`, `app.category`, `architecture.monetization`) and `docs/ux/app_ux_profile.md` (if present).

## Workflow
1. Score all **8 weighted categories** (0–10 each) per [`docs/ux/external_analyst_framework.md`](../../../docs/ux/external_analyst_framework.md): First-Impression & Onboarding, Core Loop Speed, Visual Polish & Trust, Category Competitiveness, Retention Hooks, Monetization & Paywall Clarity, Storefront / ASO Conversion, Accessibility & Edge States.
   - **Mandatory End-User Journey Probes:** Walk through *"view a subset → select multiple items → share or export them"* like a cold user: penalize controls stranded in `AppBar` far above the items they govern, mixed-intent "Menu-Medusa" dropdowns, 2–3 row outlined "pill walls" above content, `"I tapped Select — now what?"` layout jumps or hidden export buttons, and fragmented share/export flows across screens.
2. Write the mandatory **"3 Harshest Reasons a Real User Would Uninstall Within 5 Minutes"** section (zero sugarcoating).
3. Produce an **ICE-prioritized** (Impact × Confidence × Ease) top-10 improvement plan tagged as **`E2` (AI Lead)** with Ratchet destination (`G1–G3`).
4. Emit **3 Unresolved Human Uncertainties** to verify in `M3` (*Guerrilla-5*) — never declare `0` open UX questions.

## Output Contract
1. **Weighted Overall Score (`0–100`, Evidence `E2` Lead) & Store Verdict** (`Ship`, `Fix Before Launch`, `Rethink Core Loop`).
2. **8-Category Score Table** with concrete user-visible evidence.
3. **3 Harshest Reasons to Uninstall.**
4. **Top-10 ICE Backlog** (actionable user-facing improvements tagged `E2` + Ratchet tier).
5. **3 Unresolved Human Uncertainties** for `M3` (*Guerrilla-5*).
