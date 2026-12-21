# Tactile Daylight & Obsidian Vault — General Consumer App Design System (v2.1)

> **Part of the Consolidated UX Framework v2.0:** [`01_principles.md`](01_principles.md) · [`02_design_spec_and_guardrails.md`](02_design_spec_and_guardrails.md) · [`03_evaluation_playbook.md`](03_evaluation_playbook.md)  
> **Origin & Deep Synthesis:** Extracted from a full screen-by-screen teardown of **all 51 Airbnb 2025–2026 UI screens & flows** ([visual reference library](design_references/airbnb/README.md)) cross-evaluated against **MintStax's battle-tested mobile UX architecture** (`usability_rubric.md`, 4-profile `2.0x` accessibility matrix, `0.0 px` layout-stability rules, and dual Alabaster Light / Graphite Dark themes).
>
> **App Density Calibration:** Select `Editorial / Browse` (airy 2-layer shadows + `0.5 px` whisper hairline) OR `Dense Utility / Tool` (higher density + `1 px` hairline on `K2` cards + sticky list toolbar) in `docs/ux/app_ux_profile.md` to avoid blind Airbnb-ification on dense utility workflows.  
> **Machine-Readable Tokens:** [`design_tokens.json`](design_tokens.json) (W3C DTCG v2.0)  
> **Flutter Implementation:** [`packages/kit_ui/lib/design_system.dart`](../../packages/kit_ui/lib/design_system.dart)

---

## 1. Design System Evaluation: What Makes Airbnb 2025–2026 Work (and How It Merges with High-Density Utility Apps)

Studying all 51 Airbnb 2025–2026 screens alongside real utility/collector workflows reveals **10 deeper craft laws** that separate world-class consumer UI from generic flat templates:

| # | Craft Dimension | What Airbnb 2025–2026 Does Masterfully | What Proven Utility UX (MintStax) Adds | Unified System Rule (v2.1) |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **Shadow-Over-Border Card Physics** | Cards float via **two-layer ambient + key shadows** (`0 6px 20px rgba(0,0,0,0.06)` + `0 1px 3px rgba(0,0,0,0.04)`) and a whisper-faint `0.5–1 px` hairline (`#EFEFEF`). Heavy dark borders (`1.5–2 px #222222`) appear **only** on the actively selected pill/option. | Constant box dimensions (`0.0 px` Cumulative Layout Shift) + crisp `1 px` `surfaceBorder` option on `Dense Utility` `K2` cards for dense scanning. | Reserve strong borders strictly for **active selection** (`1.5 px` constant box for `0.0 px` CLS); use whisper shadows for `Editorial` and `1 px` hairlines for `Dense Utility` `K2` cards (0 box-in-box). |
| **2** | **Sentence-Case Editorial Calm** | **Zero ALL-CAPS eyebrows** anywhere in the app. Every header, pill, and stat label uses natural Sentence case (`Summer destinations for you`, `What stands out`, `Review your prices`), eliminating dashboard shouting. | Specific outcome verbs on CTAs (`Save condition`, `Add & scan next`) and zero duplicate metrics on the same screen. | Enforce **100% Sentence case** across headings, eyebrows, labels, and buttons (only exception: standard acronyms `<= 4` chars like `EUR`, `USD`, `AI`, `PDF`, `PSA`, `PRO`). |
| **3** | **Disciplined Accent Economy** | Brand accent (`Coral` / `Emerald` / `Indigo`) appears on **at most 1 hero conversion CTA** and the **active root nav tab**. Secondary buttons, modal confirms, and active filter chips use deep neutral ink (`#222222` light / `#F4F4F6` dark). | Prevents "rainbow button soup" when domain badges (status, grades, legality, price deltas) also carry semantic color. | **1 Brand CTA max per viewport.** Modal sheet primary CTAs and active filter pills default to neutral `ink.primary`. |
| **4** | **Two-Tier Dimensional Category Navigation** | Uses **3D Pedestal Tabs** (sculpted icon above label + `2.5 px` `#222222` underline + specular `NEW` badge) for top-level pillars, and **Tactile Inset Pills** (soft `#EFEFEF` active fill + `20 dp` icon) for sub-filters. | Strict uniform modal behavior per filter row (never mix dialogs and sheets in one row) + `Reset` chip first when active. | Provide both `AppPedestalTabBar` (domain pillars) and `AppCategoryPillBar` (in-screen filters). |
| **5** | **Bento Identity & Stat Architecture** | Profile & Host Menu replace long settings lists with a **Split Identity + 3-Stat Hairline Card** (avatar/emblem left, 3 stacked big tabular numbers right) + **2-Column Bento Feature Tiles** underneath. | Actionable missing-data shortcuts (*"Add cost on 3 items >"* instead of passive `—`) and slim opt-in home screens. | Use `AppBentoIdentityCard` + 2-column `AppBentoTile`s for Profiles, Dashboards, and Hub overviews. |
| **6** | **True Object Proportions & Peeking Carousels** | Horizontal carousels reveal `15–20%` of the next card (`space.sm` `12 dp` gap) with frosted glass top-left status pills (`rgba(255,255,255,0.92)`). | Respects physical domain aspect ratios (e.g. `2.5:3.5` portraits, `16:10` tickets, `1:1` albums) and shows **owned/saved indicators** directly on browse tiles. | Support configurable `aspectRatio` (`1.0`, `4/3`, `63/88`) + optional semantic owned/selected ring on `AppMediaCard`. |
| **7** | **Editorial Detail Pages & Floating Conversion Docks** | Detail pages use edge-to-edge hero media (or a `2×2` photo collage with `4 dp` inner gap), floating circular `Back / Share / Save` buttons, an overlapping `24 dp` rounded sheet, and a **floating or hairline-docked bottom conversion bar**. | Hides the root bottom navigation bar on **all** pushed sub-pages (`hidesBottomBarWhenPushed`) for `+74 dp` content room and zero CTA clash. | **Root nav on root tabs only.** Pushed detail pages use `AppStickyConversionBar` (docked or floating pill variant). |
| **8** | **Scrim-Backed `28 dp` Sheets (Zero Sheet-on-Sheet)** | Single-purpose modal sheets (`28 dp` top radius, top-right circular `×`, centered `40×4 dp` handle, optional 3D spot visual, centered headline, 1 full-width pill CTA). | Anchored `AnimatedSize` + keyboard-safe `viewInsets`, progressive disclosure (`Edit ▾` folding rare controls), and **strictly 0 sheet-on-sheet stacks**. | One active sheet max; fold <15% power options behind an inline expandable row inside the sheet. |
| **9** | **Dark-Ink Precision Control Pods** | In precision tools (e.g., Host Calendar pricing), Airbnb places **deep charcoal `#181A1F` bento control pods** on a light canvas to signal "surgical edit/inspect mode". | Camera/inspection HUDs & dark-first collector vaults (*Obsidian Graphite* `#0E1014` / `#181B22`) need zero-glare contrast without muddy navy blues. | Pair **Alabaster Daylight** (`#F7F7F5` / `#FFFFFF`) with **Obsidian Graphite** (`#0E1014` / `#181B22`)—zero legacy navy tint—plus dark precision pods for camera/chart tools. |
| **10** | **Honest Data Visualization** | Smooth scrubbing line curves with a floating circular white handle for **time-series**, and rounded-top vertical bars with a dark pill active-month selector for **periodic summaries**. | **Horizontal zero-baseline bars** with `×N.N` multipliers for discrete categories/tiers, plus coverage counts (`X of Y`) on source comparisons. | Line curves = continuous time; Vertical bars = time buckets; Horizontal bars = discrete categories/tiers. |

---

## 2. Dual-Mode Semantic Color System (WCAG 2.2 AA Verified)

Override **only** `brand.*` per application. The neutral canvas uses warm alabaster-white in Light Mode (eliminating clinical blue glare) and pure matte graphite in Dark Mode (eliminating dated navy-blue tints).

### 2.1 Neutral Surface, Border & Ink Ladder

| Token | Light (Alabaster Daylight) | Dark (Obsidian Graphite) | Contrast / Role |
| :--- | :--- | :--- | :--- |
| `surface.canvas` | `#F7F7F5` | `#0E1014` | Root scaffold canvas behind elevated white/graphite cards |
| `surface.primary` | `#FFFFFF` | `#181B22` | Primary cards, modal sheets, root bottom bar |
| `surface.elevated` | `#FFFFFF` | `#222630` | Floating search pill, floating conversion dock, popovers |
| `surface.subtle` | `#F1F1EF` | `#2A2F3B` | Secondary pill buttons, circular icon buttons, active inset pill tabs, AI quote highlights |
| `surface.precisionPod` | `#181A1F` | `#262B36` | High-contrast dark bento control pod for precision editing/camera HUDs |
| `surface.scrim` | `rgba(14,16,20,0.46)` | `rgba(5,6,8,0.72)` | Modal sheet backdrop |
| `border.whisper` | `#EFECE6` | `#282D39` | Default subtle card edge paired with ambient shadow |
| `border.hairline` | `#E5E3DD` | `#363C4B` | Section dividers, table hairlines, bottom bar top border |
| `border.strong` | `#222222` | `#F4F4F6` | Active selection border (`1.5–2 px`), active pedestal tab underline |
| `ink.primary` | `#222222` | `#F4F4F6` | Titles, prices, primary copy, neutral utility CTAs (`>= 15.2:1`) |
| `ink.secondary` | `#66666E` | `#A0A6B4` | Subtitles, metadata, inactive tab labels (`>= 5.4:1`) |
| `ink.muted` | `#8A8A93` | `#7D8494` | Non-essential hints, disabled states, chart grid labels |
| `ink.inverse` | `#FFFFFF` | `#0E1014` | Foreground on `ink.primary` or dark precision pods |

### 2.2 Swappable Brand & Semantic Status Slots

| Token | Default Light | Default Dark | MintStax Preset (Light / Dark) | Usage |
| :--- | :--- | :--- | :--- | :--- |
| `brand.primary` | `#E00B41` | `#FF385C` | `#0A684F` / `#4AE3A8` | Single hero conversion CTA, active root nav indicator, center action button |
| `brand.onPrimary` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` / `#090B0E` | Contrast-verified foreground on `brand.primary` (`>= 4.5:1`) |
| `brand.tint` | `#FFF0F3` | `#3A151E` | `#E8F7F0` / `#112B23` | Soft brand tint for owned/selected rings & subtle callouts |
| `status.success` | `#008A05` | `#34D399` | `#008A05` / `#4AE3A8` | Positive deltas, legal/verified checkmarks, owned badges |
| `status.successTint` | `#EBF9ED` | `#0E2E1C` | `#EBF9ED` / `#102C20` | Soft pill fill for positive ROI, perks, fairness banners |
| `status.warning` | `#B45309` | `#FBBF24` | `#92400E` / `#FBBF24` | Cautions, low confidence, expiring alerts |
| `status.warningTint` | `#FEF3C7` | `#33250A` | `#FEF3C7` / `#33250A` | Soft warning banner fill |
| `status.danger` | `#C13515` | `#F87171` | `#B91C1C` / `#FF7A7A` | Destructive actions, errors, missing/illegal flags |
| `status.dangerTint` | `#FEF2F2` | `#3A1414` | `#FEF2F2` / `#3A1414` | Soft error banner fill |

---

## 3. Typography (Strict 6-Step Sentence-Case Scale)

- **Strict 6 Sizes Only:** `{12, 13, 15, 18, 20, 32}` — zero arbitrary sizes (`11`, `14`, `17`, `22`).
- **Sentence Case Everywhere:** Never shout with `UPPERCASE` section headers or eyebrows.
- **Tabular Figures Mandatory:** `FontFeature.tabularFigures()` on every price, delta, count, timer, grade, and axis tick.
- **Dynamic Type (`1.0x` → `2.0x`):** AppBars and bottom nav labels scale safely (`FittedBox(scaleDown)` / flexible rows); multi-column grids switch or wrap cleanly without clipping.

| Step | Token | Size / Height | Weight | Tracking | Canonical Role |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `type.hero` | `32 / 38 sp` | `700 Bold` | `-0.7` | Portfolio total, primary valuation hero, big grade verdict |
| 2 | `type.screenTitle` | `20 / 26 sp` | `600 SemiBold` | `-0.3` | Screen titles, PDP titles, modal sheet headlines |
| 3 | `type.sectionTitle` | `18 / 24 sp` | `600 SemiBold` | `-0.2` | Section headers (`AppSectionHeader`), bento card titles |
| 4 | `type.body` | `15 / 22 sp` | `400 / 600` | `0.0` | Body prose (400), card titles (600), primary pill buttons (600) |
| 5 | `type.meta` | `13 / 18 sp` | `400 / 500` | `0.0` | Subtitles, secondary metadata, filter pills, coverage notes |
| 6 | `type.micro` | `12 / 16 sp` | `500 / 600` | `+0.1` | Root nav labels, frosted overlay badges, chart ticks, footnotes |

---

## 4. Spacing, Radii & Two-Layer Tactile Shadows

- **Spacing Grid (`4 dp` base / `8 dp` touch gap):** `4` (`2xs`), `8` (`xs` — min touch gap), `12` (`sm` — carousel gap), `16` (`md` — card padding), `20` (`lg` — screen horizontal margin), `24` (`xl` — section spacing / sheet padding), `32` (`2xl` — major editorial breaks).
- **Radii:** `12 dp` (`sm` thumbnails/bars), `16 dp` (`md` media tiles & standard cards), `20 dp` (`lg` hero/bento cards & floating docks), `24 dp` (`xl` PDP overlap sheet), `28 dp` (`sheet` modal top corners), `999 dp` (`pill` search bar, chips, buttons).
- **Two-Layer Elevation Ladder:**
  - `elevation.whisper`: `0.5 px border.whisper` + `0 2px 8px rgba(0,0,0,0.04)` (bento tiles, dense row cards).
  - `elevation.card`: `0.5 px border.whisper` + `0 6px 18px rgba(0,0,0,0.06), 0 1px 3px rgba(0,0,0,0.03)` (hero KPI cards, promo banners, timeline cards).
  - `elevation.floating`: `0.5 px border.whisper` + `0 10px 26px rgba(0,0,0,0.10), 0 2px 6px rgba(0,0,0,0.04)` (floating pill search bar, floating conversion dock, map pills).
  - `elevation.sheet`: `0 -6px 28px rgba(0,0,0,0.14)` (modal & draggable bottom sheets).

---

## 5. Complete Component & Layout Blueprint Catalogue (18 Patterns)

1. **`AppFloatingSearchBar`** — `56 dp` pill search bar (`elevation.floating`), full-width (never a redundant inline `"Search"` button stealing width), optional 2-line active context + trailing circular filter icon (`>= 44 dp`).
2. **`AppPedestalTabBar`** — Top-level pillar switcher with `32–36 dp` 3D/tactile icon above `13 sp` label, `2.5 px border.strong` active underline, and optional glossy pill badge (`NEW`).
3. **`AppCategoryPillBar`** — Horizontal filter/segment strip (`>= 44 dp` height, `0.0 px` CLS constant `1.5 px` border box). Active pill uses `surface.subtle` + `border.strong` (or `ink.primary` fill + `ink.inverse` text). Optional `Reset` chip first on start edge.
4. **`AppSectionHeader`** — Sentence-case `18 sp` SemiBold title, optional `13 sp` subtitle, optional count pill, and trailing `32 dp` circular `surface.subtle` arrow button (`44 × 44 dp` hit area) that stacks cleanly at `> 1.3x` text scale.
5. **`AppRootBottomNavBar` (Standard 5-Tab & 2-1-2 Center-Action Variant)** — Opaque `surface.primary` + `1 px border.hairline` top border (never translucent floating overlap that obscures bottom content). Supports an elevated circular center primary action (e.g., `[SCAN]` / `[CREATE]`). Hidden on all pushed sub-pages.
6. **`AppMediaCard` (Configurable Aspect Ratio + Owned/Status Ring)** — Supports `1:1`, `4:3`, or `2.5:3.5` (`63:88`) media, frosted glass top-start badge, top-end `44 dp` favorite heart, optional `brand.primary` owned border/badge (`✓ Own ×2`), and 3-line tabular metadata below.
7. **`AppBentoIdentityCard` & `AppBentoTile`** — Split profile/hub card (left circular avatar/emblem + title + subtitle; right 3 hairline-divided tabular KPIs) paired with a 2-column grid of square/rectangular bento tiles featuring mini charts, stacked photos, or quick entry points.
8. **`AppActionBannerCard`** — Horizontal card with left headline, 1-line actionable description (e.g., missing-data shortcut), compact `surface.subtle` pill button, and right `64–72 dp` 3D spot visual or thumbnail.
9. **`AppEditorialCollageHero`** — Edge-to-edge hero media or `2×2` rounded photo collage (`4 dp` inner gap) with floating circular translucent `Back`, `Share`, and `Favorite` buttons (`44 dp`), optional overlapping circular creator/set medallion, and `24 dp` rounded overlapping sheet.
10. **`AppSideBySideComparisonCard`** — Dual-panel comparison (e.g., `Your photo` vs `Official` or `EU Market` vs `US Market`) with locked aspect ratios (never collapsing to 1 unlabeled box), coverage indicator (`X of Y`), and 1-line human delta summary.
11. **`AppStickyConversionBar` (Docked & Floating Pill Variants)** — Left tabular primary value + secondary context; right `brand.primary` pill CTA (`52 dp` height). Supports hairline-docked full-width mode or floating `24 dp` rounded dock.
12. **`AppBottomSheetShell` (Progressive Disclosure Ready)** — `28 dp` top radius, `40×4 dp` handle, top-end circular `×` (`surface.subtle`), optional centered 3D spot visual, centered `20 sp` headline, inline `Edit ▾` collapsible row for `< 15%` power controls, and 1 full-width `52 dp` pill CTA. Zero sheet-on-sheet.
13. **`AppPrecisionControlPod`** — Deep charcoal (`surface.precisionPod`) rounded bento card for surgical inspection, camera reticles, centering gauges, or price-override tools.
14. **`AppTimeTrendChartCard`** — Smooth line curve for continuous time-series (`30d / 90d / 1y / All`) with horizontal hairline grid, KPI header + `status.successTint` delta pill, and interactive circular white scrub handle.
15. **`AppPeriodBarChartCard`** — Rounded-top vertical bars for monthly/weekly summaries with an `ink.primary` pill highlighting the selected period underneath.
16. **`AppCategoricalBarComparisonCard`** — Horizontal zero-baseline bars for discrete tiers/grades (`Raw`, `Tier 1–4` / `PSA 7–10`) with `×N.N` value multiplier badges and non-color-only check icon on the active row.
17. **`AppTimelineScheduleList`** — Narrow `40 dp` left date/step rail with `1 px` vertical hairline connector paired with elevated white event/step cards.
18. **`AppConversationalActionCard`** — Structured bordered white card embedded inside messaging/AI flows (thumbnail + status headline + 2-line summary + full-width `surface.subtle` pill button).

---

## 6. Motion, Layout Stability (`0.0 px` CLS) & Accessibility Contract

- **Reduced Motion Mandatory:** Always check `MediaQuery.disableAnimationsOf(context)` / `prefers-reduced-motion` and snap in `0 ms` when enabled.
- **`0.0 px` Cumulative Layout Shift:** Never animate `Border.all(width:)` between `1.0` and `2.0` without compensating padding, never insert conditional banners *above* interactive selectors, and anchor dynamic bottom sheets to `Alignment.bottomCenter`.
- **Touch & Contrast:** `>= 44 × 44 dp` touch targets (`52 dp` primary CTAs), `>= 8 dp` gap between interactive targets, `>= 4.5:1` text contrast and `>= 3.0:1` UI contrast in both Light and Dark modes, and 100% directional (`EdgeInsetsDirectional`) RTL safety.
