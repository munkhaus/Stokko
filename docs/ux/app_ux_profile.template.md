# App UX Profile — `<App Name>`

> **Thin per-app override file.** Core principles, tokens, 18 guardrails, and evaluation methods are inherited directly from `consumer-app-factory` (`docs/ux/01_principles.md`, `02_design_spec_and_guardrails.md`, `03_evaluation_playbook.md`). Do not duplicate factory rules here.

## 1. App Archetype & Density Profile
- **Primary Profile:** `Dense Utility / Tool` *(choose: `Editorial / Browse` | `Dense Utility / Tool` | `Habit / Companion`)*
- **Rationale:** `<1-line reason why this density profile fits the core loop>`

## 2. Brand Accent Overrides (WCAG 2.2 AA Verified)
- **Light Mode:** `brand.primary = #...` (`onPrimary = #...`, `tint = #...`)
- **Dark Mode:** `brand.primary = #...` (`onPrimary = #...`, `tint = #...`)

## 3. Domain-Specific Anti-Bias Lens (Optional)
- **Secondary segment / domain guard:** `<e.g., MTG 8-criteria lens so Pokémon strengths never inflate Magic scores; or medical/finance disclaimer check>`

## 4. Current Release Mini-HEART Goals & Counter-Metrics (`2–3` Scoped Goals Max)
| HEART Category | Goal (User Outcome) | Metric (Baseline → Target) | Paired Counter-Metric (Anti-Goodhart) |
| :--- | :--- | :--- | :--- |
| **Task Success / Adoption** | First core action completed effortlessly | % completing core loop `< 30s` (`__% → __%`) | Undo / error rate on first session |
| **Retention** | Users return on Day 7 | D7 active retention (`__% → __%`) | Day-1 uninstalls / notification opt-outs |
| **Happiness** | Users trust results and feel zero pressure | Post-task SEQ (`__/7 → >= 5.5/7`) | 1–2★ paywall/friction review share |
