# Consumer App Usability Rubric (8 Weighted Dimensions)

Target Release Shield gate: **Overall Score >= 95%** with **0 S4 (Blocker)** and **0 S3 (Major)** findings across all configured `ui_audit.profiles` (Light & Dark, `360x800`, `2.0x` text scale, and RTL if enabled).

## Nielsen Severity Scale
- **S4 (Blocker):** Crash, data loss, impossible core task, clipped/unreadable primary CTA, broken Account Deletion or Restore Purchases.
- **S3 (Major):** RenderFlex overflow, touch target `< 44 dp`, WCAG AA contrast failure, overlapping interactive controls, mid-word Latin break on button/headline.
- **S2 (Minor):** Visual clutter, inconsistent spacing/radius, redundant secondary badge, missing skeleton loader.
- **S1 (Cosmetic):** Subtle alignment or microcopy polish.

## 8 Weighted Dimensions (0–10 each → 0–100%)
1. **Task Efficiency & Tap Budget (18%)** — Core loop completed in `<= 2 taps`; smart defaults minimize typing.
2. **Visual Hierarchy & 3-Second Comprehension (15%)** — Single clear job per screen; unmistakable thumb-zone CTA.
3. **Layout Stability & Responsive Reflow (15%)** — Zero overflows, zero overlaps, clean `360x800` + `2.0x` text scale + RTL reflow, `0 px` CLS.
4. **Accessibility & Contrast (14%)** — WCAG 2.2 AA (`>= 4.5:1` text, `>= 3.0:1` UI) in Light & Dark; `>= 44 dp` targets; tooltips & semantics.
5. **Component Consistency & Navigation (12%)** — Unified cards (`16 dp`), pills (`999 dp`), no Sheet-on-Sheet, predictable Back/Home navigation.
6. **Error Recovery & Safe Escape (10%)** — Instant Undo, graceful offline/empty/error states, zero dead ends.
7. **Microcopy & Localization Quality (8%)** — Plain human language, zero jargon/duplicates, 100% `gen-l10n` ARB coverage.
8. **Delight, Motion & Perceived Speed (8%)** — Optimistic UI, skeletons, purposeful haptics, reduced-motion compliance.
