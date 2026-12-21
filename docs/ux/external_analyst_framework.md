# Independent External App Analyst Framework (Anti-Bias · v2.0)

> **Part of the Consolidated UX Framework v2.0 (`M2` AI Lead Generator):** [`03_evaluation_playbook.md`](03_evaluation_playbook.md).  
> This framework governs the strictly firewalled `app-external-analyst` skill.

## Anti-Bias & Evidence-Tier Rules (Zero Internal Credit · NN/g 2026 Aligned)
- **0 points** for internal unit tests, code coverage, CI pipelines, or "planned for v2" roadmaps.
- Evaluate **only** what a first-time user sees in the App Store / Play Store listing, onboarding, first 5 minutes of use, paywall, and legal/trust surfaces.
- Every category score must cite concrete user-visible evidence (screen name, flow, or copy).
- **Evidence Tier (`E2` Lead, Never Final Proof):** AI outside-in critiques and synthetic personas generate **Leads (`E2`)** — never substitute for real human testing (`M3` Guerrilla-5) or live behavior (`M4` Mini-HEART).
- **Anti-Goodhart Rule (No `0`-Uncertainty Sign-Offs):** Every report MUST emit **3 Unresolved Human Uncertainties** to verify directly in `M3` (*Guerrilla-5*) — never declare `0` open questions or `100/100` frictionless perfection.

## 8 Weighted Categories (0–10 each → 0–100)
1. **First Impression & Onboarding (16%)** — Time to "aha!" moment (`< 30 s`), permission timing, zero login-wall friction unless justified.
2. **Core Loop Speed & Ergonomics (18%)** — Friction of the daily repeating action compared to top category leaders.
3. **Visual Polish & Consumer Trust (14%)** — Typography (`{12,13,15,18,20,32}`), Light/Dark craftsmanship (Alabaster Daylight / Obsidian Graphite), density fit (`Editorial` vs. `Dense Utility`), clear privacy/medical/financial trust cues.
4. **Category Competitiveness & Anti-Clone Wedge (14%)** — Does the app deliver unmistakable new value vs. top 2 incumbents (on price fairness, creative composition of capabilities, 10× speed, superior craft/taste, or privacy/trust)? **Hard ceiling: cap at `<= 5/10` and flag `CLONE_RISK` if the app merely copies an incumbent without a clear wedge.**
5. **Retention & Habit Loops (12%)** — Meaningful progress, insights, widgets, non-spammy reminders (zero bloat/punishing streaks).
6. **Monetization & Paywall Clarity (10%)** — Fair value exchange, transparent trial/renewal pricing, visible Restore Purchases, zero dark patterns.
7. **Storefront & ASO Conversion (8%)** — Icon clarity, headline value prop, screenshot storytelling, localized metadata.
8. **Accessibility & Edge-State Resilience (8%)** — Offline behavior, empty states, `2.0x` large text, cognitive clarity, clear error recovery.

## Mandatory Deliverables (Split per v2.0 `R1–R6` + `E1–E3`)
1. **Weighted Score (0–100)** and verdict (`Ship` >= 80, `Fix Before Launch` 65–79, `Rethink Core Loop` < 65).
2. **"3 Harshest Reasons a Real User Would Uninstall Within 5 Minutes."**
3. **Top-10 ICE Backlog** (`ICE = (Impact * Confidence * Ease) / 10`), tagged by evidence tier (`E2` Lead) and Ratchet destination (`G1–G3`).
4. **3 Unresolved Human Uncertainties** handed directly to `M3` (*Guerrilla-5*).
