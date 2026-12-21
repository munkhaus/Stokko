# App UX Profile — Stokko

> **Thin per-app override file.** Core principles, tokens, 18 negative guardrails, and `M1–M4` evaluation playbooks are synced from `consumer-app-factory` (`docs/ux/01_principles.md`, `02_design_spec_and_guardrails.md`, `03_evaluation_playbook.md`).

## 1. App Archetype & Density Profile
- **Primary Profile:** `Dense Utility / Tool`
- **Rationale:** Investing & portfolio signal workflows require crisp tabular numbers (`tabularFigures()`), `1 px` `K2` card boundaries for dense scanning, honest time-series charts, and a sticky single-row toolbar touching list items.

## 2. Brand Accent Overrides (WCAG 2.2 AA Verified)
- **Light Mode (`#F6F4EE`):** `brand.primary = #0F766E`, `accent = #C85A32`.
- **Dark Mode (`#111312`):** Matte dark charcoal surface (zero legacy navy-blue).
- **Typography Migration Note:** Current `lib/core/theme/design_tokens.dart` uses `[12, 14, 16, 20, 24, 32]`; migrate to locked v2.1 `{12, 13, 15, 18, 20, 32}` on the next theme touch.

## 3. Domain-Specific Anti-Bias Lens
- **Investing & Financial Clarity (`pack-investing-signals`):** Always verify non-advice disclaimers, numeric grounding (zero hallucinated figures), honest time-range chart axes, and clear risk/return framing without dark patterns.

## 4. Current Release Mini-HEART Goals & Counter-Metrics (`3` Scoped Goals)
| HEART Category | Goal (User Outcome) | Metric (Target) | Paired Counter-Metric (Anti-Goodhart) |
| :--- | :--- | :--- | :--- |
| **Task Success / Adoption** | First watchlist/signal review in `< 30s` | `>= 80%` unassisted in Guerrilla-5 (`100%` core flow) | Misunderstood signal / hesitation `> 10s` rate |
| **Retention** | Investors return weekly for portfolio checks | D7 active retention above baseline | Day-1 uninstalls & notification opt-outs |
| **Happiness** | Signal explanations feel transparent & trustworthy | Guerrilla-5 `SEQ >= 5.5/7` | 1–2★ confusion or paywall-complaint share |
