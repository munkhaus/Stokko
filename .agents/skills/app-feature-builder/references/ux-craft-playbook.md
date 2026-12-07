# Mobile UX Craft Playbook (Flutter Consumer Grade)

Apply these standards to every consumer-facing screen, sheet, and interaction.

## 1. Visual Hierarchy & Layout Rhythm
- **One job per screen:** Users must understand the screen and primary action in `< 3 s`.
- **Thumb-zone primary CTA:** Place the primary action at the bottom thumb zone (`>= 48 dp` height, `>= 44 dp` minimum for all interactive targets, `>= 8 dp` spacing).
- **Consistent geometry:** `16 dp` card radius, `999 dp` pill buttons/chips, `16 dp` horizontal screen gutter, `12 dp`–`20 dp` vertical rhythm.
- **Zero Sheet-on-Sheet:** Never open a modal bottom sheet on top of another bottom sheet; push a dedicated sub-page or transition inline.
- **Button polarity:** Secondary / Cancel on the left, Primary / Confirm on the right.

## 2. Perceived Performance & 0 px CLS
- **Optimistic UI:** Reflect toggles, logs, and favorites immediately; roll back with a snackbar only on failure.
- **Skeletons over spinners:** Match the exact height/geometry of loaded cards to achieve `0 px` Cumulative Layout Shift (CLS).
- **60/120 fps discipline:** Keep `build()` pure, use `const` widgets, avoid `Opacity` animations over heavy subtrees, and cache decoded images with `cacheWidth`/`cacheHeight`.

## 3. Haptics, Motion & Mistake Tolerance
- **Haptic vocabulary:**
  - `HapticFeedback.selectionClick()` — tab/filter/chip switches.
  - `HapticFeedback.lightImpact()` — primary log/add completion.
  - `HapticFeedback.mediumImpact()` — milestone/goal achieved.
  - `HapticFeedback.heavyImpact()` — destructive confirmation or error boundary.
- **Reduced motion:** Respect `MediaQuery.disableAnimationsOf(context)` on every custom `Animated*` widget.
- **Undo over confirmation popups:** Prefer instant deletion/archiving with a 5-second Undo snackbar instead of blocking "Are you sure?" dialogs (reserve confirmation dialogs for irreversible account/data wipes).

## 4. Inclusive & RTL-Safe Accessibility
- Use `EdgeInsetsDirectional`, `AlignmentDirectional`, and `TextDirection`-aware icons so RTL locales (`ar`, `he`) mirror cleanly.
- Every `IconButton` requires a semantic `tooltip`.
- Test reflow at `360x800` with `2.0x` text scale: never truncate critical numbers or primary button labels.
