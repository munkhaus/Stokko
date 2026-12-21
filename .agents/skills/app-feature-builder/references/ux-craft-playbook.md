# Mobile UX Craft Playbook (Flutter Consumer Grade · v2.1)

> **SSoT Reference:** [`docs/ux/01_principles.md`](../../../../docs/ux/01_principles.md) · [`docs/ux/02_design_spec_and_guardrails.md`](../../../../docs/ux/02_design_spec_and_guardrails.md) (18 Negative Guardrails).

Apply these standards to every consumer-facing screen, sheet, and interaction.

## 1. Visual Hierarchy & Layout Rhythm
- **One job per screen:** Users must understand the screen and primary action in `< 3 s`. Max `1` primary brand CTA per viewport.
- **Thumb-zone primary CTA:** Place the primary action at the bottom thumb zone (**`52 dp`** height, `48 dp` min in compact docks; `>= 44 dp` minimum for all interactive targets, `>= 8 dp` spacing).
- **Consistent geometry (v2.1):** `16 dp` standard cards, `20 dp` hero/bento cards, `28 dp` modal bottom sheets, `999 dp` pill buttons/chips, `16–20 dp` horizontal screen gutter, `12–20 dp` vertical rhythm. Respect the app's density profile (`Editorial` / `Dense Utility` / `Habit`) in `docs/ux/app_ux_profile.md`.
- **Zero Sheet-on-Sheet:** Never open a modal bottom sheet on top of another bottom sheet; push a dedicated sub-page or transition inline.
- **Button polarity:** Secondary / Cancel on the left, Primary / Confirm on the right.

## 2. Perceived Performance & 0.0 px CLS
- **Optimistic UI:** Reflect toggles, logs, and favorites immediately; roll back with a snackbar only on failure.
- **Skeletons over spinners:** Match the exact height/geometry of loaded cards to achieve `0.0 px` Cumulative Layout Shift (CLS).
- **60/120 fps discipline:** Keep `build()` pure, use `const` widgets, avoid `Opacity` animations over heavy subtrees, and cache decoded images with `cacheWidth`/`cacheHeight`.

## 3. Haptics, Motion & Mistake Tolerance
- **Haptic vocabulary:**
  - `HapticFeedback.selectionClick()` — tab/filter/chip switches.
  - `HapticFeedback.lightImpact()` — primary log/add completion.
  - `HapticFeedback.mediumImpact()` — milestone/goal achieved.
  - `HapticFeedback.heavyImpact()` — destructive confirmation or error boundary.
- **Reduced motion:** Respect `MediaQuery.disableAnimationsOf(context)` on every custom `Animated*` widget (`0 ms` snap).
- **Undo vs. Confirmation (Locked v2.1 Rule):** Reversible local actions execute immediately with a **5-second Undo snackbar** (0 blocking popups). Reserve confirmation dialogs and `PopScope` guards strictly for **irreversible deletion** or **`> 30 s` of lost user work**.

## 4. Inclusive & RTL-Safe Accessibility
- Use `EdgeInsetsDirectional`, `AlignmentDirectional`, and `TextDirection`-aware icons so RTL locales (`ar`, `he`) mirror cleanly.
- Every `IconButton` requires a semantic `tooltip`.
- Test reflow at `360x800` with `2.0x` text scale: never truncate critical numbers or primary button labels.

## 5. Surface Grammar (`K1–K3`), Sticky Bottom Bars (`B1–B3`), Honest Charts & Zero-Jump Edits
- **Box vs. No-Box (`K1–K3`):**
  - `K1` Open Canvas (`deepBackground`): search bars, filter/module pills, section headers, and grids rest directly on the canvas.
  - `K2` Single-Layer Feature Card (`20 dp` `surfaceCard` + `1px` border): grouped KPIs, interactive control cards, and grouped navigation/settings lists — always placed on contrasting `deepBackground` (never white card on white sheet).
  - `K3` Zero Box-in-Box: sub-sections inside an outer `K2` card render `embedded: true` separated only by `1px` hairlines — never nested bordered/shadowed boxes.
- **Systematic Sticky Bottom Bars (`B1–B3`):**
  - `B1` Work/decision/create sub-pages share one canonical opaque sticky bottom bar (`1px` top hairline + `SafeArea` + stacked reflow at `>= 1.55x` that **never drops secondary CTAs**).
  - `B2` Read-only, instant-pick, and auto-save sub-pages have **no** sticky bottom bar.
  - `B3` Root tabs never stack a second bottom bar over the main bottom nav bar (hide root nav during fullscreen camera and multi-select).
- **Single Workspace Selector & Progressive Feature Modules:** Never mix top-level universe/workspace links inside feature tab bars (keep workspace switching in ONE dedicated startup/hub screen). Model optional specialized asset types as data-driven modules hidden from the main home header until the user owns data in that category.
- **Time-Series Chart Honesty & Font Inheritance:** Plot time-window charts (`7d/30d/90d/1y/All`) proportionally along real time with visible X-axis labels and a constant-height data-coverage note when history is shorter than the window (never identical curves across windows, never fabricated `0%` deltas). Always inherit `DefaultTextStyle.of(context).style` in `CustomPainter` `TextPainter` calls so canvas labels render real fonts instead of Ahem blocks in headless tests.
- **Zero Scroll-Jump on In-Page Edits:** Never unmount or resize hero cards/rows *above* interactive chips/controls when toggling states (including empty/unpriced variants); preserve the control card's viewport anchor (`ScrollController` + post-frame anchor compensation).

## 6. Spatial Proximity, 4-Question MECE Menus, Anti-Pill-Wall & Multi-Select Continuity
- **Controls Touching Their Target:** Place controls that filter, sort, select, or share a list/grid **sticky directly above the items they govern** — never stranded in the global `AppBar` above a Hero/summary card (`> 150 dp` away).
- **4-Question MECE Separation (Anti-"Menu-Medusa"):** Separate (1) *Scope/Folder picker*, (2) *Display/Sort/Filter (`0` DB mutation)*, (3) *Unified Share & Export hub (with explicit scope header + active-link manager)*, and (4) *Select/Mutate mode*. Never mix filters, navigation (`›`), batch DB mutations, and exports inside one dropdown.
- **Anti-Pill-Wall (1 Calm Toolbar Row):** Never stack `2+` rows of outlined pill buttons above content at `1.0x` scale. Use **at most 1 outlined anchor pill** (active scope/folder on the left) + **borderless controls** (`Colors.transparent`, `0` border when inactive; compact filled badge only when active) on the right, inline in-place search (`0 px` jump), `LayoutBuilder` width caps for `360px` long locales, and zero duplicate active-filter chips repeating the scope pill.
- **Multi-Select Continuity (*"I tapped Select — now what?"*):** Show the selection bottom action bar immediately at `0 selected` (`0 px` layout jump), mark selected items with positive brand accent (never alarm-red), stay in `Select` when deselecting to `0`, and preserve selection when a sheet is canceled.
