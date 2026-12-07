# Independent External App Analyst Framework (Anti-Bias)

This framework governs the strictly firewalled `app-external-analyst` skill.

## Anti-Bias Rules (Zero Internal Credit)
- **0 points** for internal unit tests, code coverage, CI pipelines, or "planned for v2" roadmaps.
- Evaluate **only** what a first-time user sees in the App Store / Play Store listing, onboarding, first 5 minutes of use, paywall, and legal/trust surfaces.
- Every category score must cite concrete user-visible evidence (screen name, flow, or copy).

## 8 Weighted Categories (0–10 each → 0–100)
1. **First Impression & Onboarding (16%)** — Time to "aha!" moment (`< 30 s`), permission timing, zero login-wall friction unless justified.
2. **Core Loop Speed & Ergonomics (18%)** — Friction of the daily repeating action compared to top category leaders.
3. **Visual Polish & Consumer Trust (14%)** — Typography, Light/Dark craftsmanship, zero generic template feel, clear privacy/medical/financial trust cues.
4. **Category Competitiveness & Anti-Clone Wedge (14%)** — Does the app deliver unmistakable new value vs. top 2 incumbents (on price fairness, creative composition of capabilities, 10× speed, superior craft/taste, or privacy/trust)? **Hard ceiling: cap at `<= 5/10` and flag `CLONE_RISK` if the app merely copies an incumbent without a clear wedge.**
5. **Retention & Habit Loops (12%)** — Meaningful progress, streaks/insights, widgets, non-spammy reminders.
6. **Monetization & Paywall Clarity (10%)** — Fair value exchange, transparent trial/renewal pricing, visible Restore Purchases, zero dark patterns.
7. **Storefront & ASO Conversion (8%)** — Icon clarity, headline value prop, screenshot storytelling, localized metadata.
8. **Accessibility & Edge-State Resilience (8%)** — Offline behavior, empty states, large text, clear error recovery.

## Mandatory Deliverables
1. **Weighted Score (0–100)** and verdict (`Ship` >= 80, `Fix Before Launch` 65–79, `Rethink Core Loop` < 65).
2. **"3 Harshest Reasons a Real User Would Uninstall Within 5 Minutes."**
3. **Top-10 ICE Backlog:** `ICE = (Impact * Confidence * Ease) / 10`.
