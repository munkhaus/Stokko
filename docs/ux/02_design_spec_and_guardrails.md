# 02 — Design Specification & 18 Negative Guardrails (Layer 2: Concrete What)

> **Single Source of Truth (SSoT) — Layer 2 of 3 (v2.1).**  
> Translates [`01_principles.md`](01_principles.md) into one non-contradictory set of tokens, app density profiles, surface grammar, and **18 hard negative guardrails** designed to survive AI context compression and be enforced in CI wherever possible.  
> - Machine-readable tokens: [`design_tokens.json`](design_tokens.json)  
> - Full component catalogue (18 patterns): [`design_system.md`](design_system.md)  
> - Evaluation & scoring: [`03_evaluation_playbook.md`](03_evaluation_playbook.md)

---

## 1. Locked Token & Geometry Truth (Zero Contradictions Across Repos)

| Token / Rule | Locked v2.1 Standard |
| :--- | :--- |
| **Typography Scale (Strict 6 Steps)** | **`{12, 13, 15, 18, 20, 32}`** (`micro`, `meta`, `body`, `sectionTitle`, `screenTitle`, `hero`) + mandatory `FontFeature.tabularFigures()` on all prices, counts, timers, deltas, and axes. |
| **Casing** | **100% Sentence case** across headings, eyebrows, labels, pills, and buttons. Only exception: standard acronyms `<= 4` chars (`EUR`, `USD`, `AI`, `PDF`, `PSA`, `MTG`, `PRO`). |
| **Dual-Mode Neutral Canvas** | **Alabaster Daylight (Light):** `#F7F7F5` canvas / `#FFFFFF` primary / `#222222` ink (`>= 15.2:1`).<br>**Obsidian Graphite (Dark):** `#0E1014` canvas / `#181B22` primary / `#F4F4F6` ink. **Zero legacy navy-blue tints** (`#0F172A`, `#0A1226`, `#080E1F`). |
| **WCAG 2.2 AA Contrast** | `>= 4.5:1` normal text, `>= 3.0:1` large text/UI controls in BOTH Light and Dark (selected and unselected states; zero implicit white-on-white chips/buttons). Never communicate status by color alone. |
| **Touch Targets & Spacing** | Min target **`>= 44 × 44 dp`** · Primary CTA height **`52 dp`** (`48 dp` min in compact docks) · Min gap **`>= 8 dp`** · `4 dp` grid (`4, 8, 12, 16, 20, 24, 32`). |
| **Radii Ladder** | `12 dp` thumbnails/bars · **`16 dp`** standard cards · **`20 dp`** hero/bento cards & docks · `24 dp` detail overlap sheet · **`28 dp`** modal bottom sheets · **`999 dp`** pills, chips & buttons. |
| **Undo vs. Confirmation** | Reversible local action → **instant execution + 5s Undo snackbar** (0 blocking dialog). Irreversible deletion or `> 30s` of lost user work → **explicit confirmation / `PopScope`**. |
| **Haptics & Motion** | `selectionClick` (tab/chip) · `lightImpact` (add/log) · `mediumImpact` (milestone) · `heavyImpact` (destructive/error). Mandatory `MediaQuery.disableAnimationsOf(context)` (`0 ms` snap) and `0.0 px` CLS. |

---

## 2. App Density Profiles (Preventing Blind "Airbnb-ification")

Every app declares its primary profile in `docs/ux/app_ux_profile.md`:

| Profile | Best For | Surface & Toolbar Rhythm |
| :--- | :--- | :--- |
| **`Editorial / Browse`** | Discovery, recipes, catalogs, media browsing | Airy spacing, **two-layer ambient + key shadows** with `0.5 px` whisper hairline, peeking carousels (`15–20%` next card), top floating search pill allowed as primary entry. |
| **`Dense Utility / Tool`** | Scanners, portfolios, finance, inventory, decluttering | Higher information density, `1 px surfaceBorder` on `K2` cards for crisp scanning, **sticky single-row toolbar directly above the list/grid** (below Hero cards), 1-tap inline controls. |
| **`Habit / Companion`** | Daily trackers, wellness, coaching | Calm single-focus canvas, one unmistakable daily CTA, gentle progress cues without punishing streaks. |

*All three profiles share the same Surface Grammar (`K1–K3`), Sticky Bottom Bar contract (`B1–B3`), 4-Question MECE separation, and native OS idioms (Android Predictive Back, iOS swipe-back, native share sheets, Dynamic Type, OS haptics).*

---

## 3. Core Structural Grammar (Compact Reference)

- **Box vs. No-Box (`K1–K3`):**
  - `K1` **Open Canvas (`surface.canvas`):** Search inputs, filter/module pills, section headers, and grids rest directly on the canvas.
  - `K2` **Single-Layer Feature Card:** Grouped KPIs, interactive control cards, and grouped settings lists on contrasting canvas (never white-on-white).
  - `K3` **Zero Box-in-Box:** Sub-sections inside a `K2` card render `embedded: true` separated only by `1 px` hairlines.
- **Sticky Bottom Bars (`B1–B3`):**
  - `B1` Work/decision/create sub-pages use one opaque sticky bottom bar (`1 px` top hairline, `SafeArea`, stacks cleanly at `>= 1.55x` without dropping secondary CTAs).
  - `B2` Read-only, instant-pick, and auto-save sub-pages have **no** sticky bottom bar.
  - `B3` Root tabs show only the opaque root bottom nav bar (hidden on all pushed sub-pages, fullscreen camera, and multi-select).
- **4-Question MECE Separation (Anti-"Menu-Medusa"):** Keep strictly separate: (1) *Scope/Folder* (max 1 outlined anchor pill left), (2) *Display/Sort/Filter* (`0` DB mutation, borderless right), (3) *Unified Share & Export hub* (explicit scope + active links), and (4) *Select/Mutate mode* (persistent thumb-zone bar from `0 selected`, positive brand checkmarks).

---

## 4. The 18 Hard Negative Guardrails (Enforcement-Tagged)

> **Why negative guardrails?** Large-scale coding-agent research (`arXiv:2604.11088`, 2026) shows concise negative constraints outperform verbose prose guidance, while context-compression research (Dec 2026) shows up to **83% of prose-only rules vanish in long sessions**. Every critical rule below is tagged by enforcement level:
> - **`G1` (CI / Linter / Typed `kit_ui` — 100% survival)**
> - **`G2` (Headless UI-Audit / Maestro E2E — ~95% survival)**
> - **`G3` (Compact prompt guardrail — re-injected during design/review)**

1. **NEVER** place `> 1` primary brand CTA per viewport or `> 2` competing primary actions. `[G2]`
2. **NEVER** display the root bottom nav bar on pushed sub-pages (`hidesBottomBarWhenPushed`) or stack two bottom bars simultaneously. `[G1]`
3. **NEVER** open a modal bottom sheet on top of another bottom sheet (0 Sheet-on-Sheet). `[G1]`
4. **NEVER** nest a bordered/shadowed card inside an outer card (`K3` zero box-in-box) or place a white card on a white canvas. `[G2]`
5. **NEVER** place catch-all `⋮` / `Tools` drawers in top bars of root tabs or detail pages, or leave any user feature reachable only via `⋮` or an unlabeled icon. `[G1]`
6. **NEVER** strand list/grid controls (filter, sort, select, share) in the global `AppBar` above a Hero card (`> 150 dp` away) — keep them sticky directly above the items they govern. `[G2]`
7. **NEVER** stack `2+` rows of outlined pill buttons above content at `1.0x` (*Anti-Pill-Wall*: max `1` outlined anchor pill + borderless controls; zero duplicate active-filter chips repeating the scope pill). `[G1/G2]`
8. **NEVER** mix Scope, Display/Sort, Share/Export, and Batch Mutation inside one dropdown (*Menu-Medusa*). `[G3]`
9. **NEVER** leave an empty vacuum at `0 selected` in `Select` mode, use alarm-red for selected item marks, drop selection on modal cancel, or allow `> 0 px` layout/scroll jumps on state/filter toggles. `[G2]`
10. **NEVER** ship touch targets `< 44 × 44 dp`, gaps `< 8 dp`, `shrinkWrap` tap areas, or `VisualDensity.compact` on interactive controls. `[G1]`
11. **NEVER** violate WCAG 2.2 AA contrast (`< 4.5:1` text / `< 3.0:1` UI) or rely on implicit M3 chip/button defaults that produce white-on-white states in Light or Dark mode. `[G1]`
12. **NEVER** use font sizes outside `{12, 13, 15, 18, 20, 32}`, ALL-CAPS headings/buttons/eyebrows, or prices/metrics without `tabularFigures()`. `[G1]`
13. **NEVER** use legacy navy-blue dark surfaces (`#0F172A`, `#0A1226`, `#080E1F`), raw `AppBar` on sub-pages, raw `Navigator.push` bypassing central routing, or deprecated `WillPopScope`. `[G1]`
14. **NEVER** allow unguarded data loss on multi-step/editing flows (require `PopScope`) or block reversible local actions with confirmation dialogs (use 5s Undo). `[G1/G3]`
15. **NEVER** render identical curves across different time-range tabs, bare side-by-side source prices without coverage counts (`X of Y`) and plain delta text, or `CustomPainter`/`TextPainter` labels without inheriting `DefaultTextStyle`. `[G2/G3]`
16. **NEVER** ignore `MediaQuery.disableAnimationsOf(context)`, hardcode left/right instead of `Directional` (RTL), or ship primary controls without `Semantics(identifier:)` and `IconButton` tooltips. `[G1]`
17. **NEVER** introduce locking global user-profile presets (use direct views/filters; keep progressive `0`-item modules discoverable within `<= 2` taps) or place third-party trademark logos in app chrome. `[G3]`
18. **NEVER** treat synthetic AI persona scores or `100/100` offline audits as final proof of real-user comprehension or Product-Market Fit. `[G3]`
