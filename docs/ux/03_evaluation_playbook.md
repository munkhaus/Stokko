# 03 — Consolidated UX Evaluation Playbook (Layers 3–5: Methods, Gates & Output)

> **Single Source of Truth (SSoT) — Layer 3 of 3 (v2.0).**  
> Consolidates all UX analysis dimensions (`A1–A6`), evaluation methods (`M1–M4`), the single unified 8-dimension usability rubric, Anti-Goodhart counter-metrics, realistic solo+AI cadence, and the standardized v2.0 output format (`R1–R6` + `E1–E3`).  
> - Principles: [`01_principles.md`](01_principles.md)  
> - Tokens & 18 Negative Guardrails: [`02_design_spec_and_guardrails.md`](02_design_spec_and_guardrails.md)

---

## 1. The 6 Orthogonal Analysis Dimensions (`A1–A6`)

Slice any UX audit, redesign, or system review cleanly along these six axes:

1. **`A1` Abstraction Level:** Keep **Principles** (`01_principles.md`), **Spec & Guardrails** (`02_design_spec_and_guardrails.md`), **Methods** (`M1–M4`), **Gates & Counter-Metrics**, and **Results** (`R1–R6`) strictly separated.
2. **`A2` Perspective & Evidence Matrix (Hard Boundary Between Synthetic Leads & Real Evidence):**

| | **Inside-Out** *(Knows code & intent)* | **Outside-In** *(Blank slate / Real user)* |
| :--- | :--- | :--- |
| **Machine / Deterministic** *(Evidence `E1` on technical defects)* | **Q1 — Static Guards & Unit/Widget (`L1–L3`)**<br>Analyzer, CI guards, typography, WCAG, `>= 44 dp`, `PopScope`, routing, l10n. | **Q2 — Rendered UI & Real Binary (`L4–L5`)**<br>4-profile Headless UI-Audit (`360×800`, `2.0x`, Light/Dark, RTL), Before\|After PNG diffs, Maestro Black-Box E2E (`6–8` core flows). |
| **AI-Simulated / Expert** *(Strictly `E2` Leads / Hypotheses)* | **Q3a — Design Blueprint & Coaching**<br>Pre-Code Journey Blueprint, `app-ux-studio --coach` (Option A/B), domain review. | **Q3b — Firewalled AI Lead Generator**<br>4-Profile Think-Aloud + Blind-Find · `app-external-analyst` (`CLONE_RISK`, 3 uninstall reasons). *Never final proof.* |
| **Real Humans & Live Behavior** *(Highest Evidence `E1` on UX/PMF)* | **Q4a — Post-Launch Outcomes (`M4`)**<br>Mini-HEART (`2–3` scoped goals + counter-metrics) + monthly 1–3★ review & crash triage. | **Q4b — Real User Hands (`M3`)**<br>Pre-Code clickable HTML prototype (`3–5` users) · Pre-Launch **Guerrilla-5** (`5 × 15 min` on real device + SEQ) · `SUS-15` (major releases only). |

3. **`A3` Design Scale & App Archetype:** `Micro (Token/Component)` → `Screen (Composition/Proximity)` → `Flow (Journey/State)` → `System (Architecture/i18n)` → `Market (Wedge/Paywall/ASO)`, calibrated against the app's declared profile (`Editorial / Browse`, `Dense Utility / Tool`, or `Habit / Companion`).
4. **`A4` Lifecycle Stage:** `Phase 0 Discovery & Prototype` → `Phase 1–3 Inner Loop` → `Phase 4 Release Shield & Guerrilla-5` → `Phase 5 Post-Launch Mini-HEART & Ratchet`.
5. **`A5` User, Context, Cognitive & OS Stress:** Experience spectrum (novice → power) · one-handed/compact `360×800`/poor light · `2.0x` text/long locales/CJK/RTL/Reduced Motion/`Semantics` · **cognitive accessibility & trust copy** (clarity under stress, honest uncertainty) · **2026 native OS idioms** (Predictive Back, iOS swipe-back, native share/haptics/Dynamic Type).
6. **`A6` Enforcement & Survival Tier (Countering 83% Context-Compression Rule Loss):**
   - `G1` Hard CI guard / typed `kit_ui` (`100%` survival)
   - `G2` Automated UI-audit / Maestro E2E (`~95%` survival)
   - `G3` Compact negative prompt guardrail (`<= 18` lines)
   - `G4` Long prose docs (`< 20%` survival — context only, never sole enforcement).

---

## 2. The 4 Streamlined Evaluation Methods (`M1–M4`)

### `M1` — Automated Guardrail & Rendering Verification (`E1` Technical Evidence)
- **Layers:** `L1` Inner Loop (`fast_check.sh --quick`, `2–15s`), `L2` Pre-PR (`fast_check.sh`, `15–45s`), `L4` Headless 4-profile UI-Audit (`>= 95%`, `0` S4/S3, `0`-vision-token Before\|After PNG diff via `tool/compare_ui_audit.py`), and `L5` Maestro Black-Box E2E (`6–8` core flows via `Semantics(identifier:)`).
- **Pre-Code Journey Blueprint:** Before multi-screen or toolbar rewrites, verify Spatial Proximity, 4-Question MECE, and `Browse ↔ Select ↔ Search` continuity with a comparative table + flow diagram + clickable HTML preview.

### `M2` — AI Hypothesis Generator & Blind-Find (`E2` Leads ONLY — Never Final Proof)
> **NN/g 2026 Rule:** *"With synthetic users, no actual users are being studied. Treat what they say as a lead to check, not as evidence."*
- Combines **4-Profile First-Time Think-Aloud + Blind-Find** (4 archetypes: Novice Light, Busy Everyday Dark, Secondary/Power, Finance/Advanced; blank-slate rule; 5 questions per screen; 1–2 blind tasks without menu knowledge; hard `< 9.0/10` ceiling on hidden menus `> 6` items, no-ops, flat sheets `> 10` rows, or unlabeled icons) and **Firewalled External App Analyst** (`>= 80/100`, `CLONE_RISK <= 5/10`, mandatory *"3 Harshest Reasons to Uninstall in 5 Minutes"*, ICE backlog).
- **Anti-Goodhart Rule:** **`0`-finding / `100/100` synthetic sign-offs are forbidden.** Every `M2` run MUST emit **"Top 3 Unresolved Human Uncertainties"** to test directly in `M3` (*Guerrilla-5*).

### `M3` — Real Human Empiricism: Guerrilla-5 Protocol (`E1` UX Evidence)
Replaces heavy 15-person lab studies in routine releases with a fast, realistic human loop (~2–2.5 hours total):
- **Pre-Code (Phase 0/1):** Show a clickable HTML prototype to **3–5 real target users** (`15 min` each, 3 real-world tasks + 1 **Single Ease Question (SEQ 1–7)** per task) to test risky assumptions *before* writing Flutter code.
- **Pre-Launch (Phase 4):** Run **Guerrilla-5** — **5 real target users × 15 min** on real phones with the real APK/TestFlight build (3–4 core tasks, zero hints unless stuck `> 2×` target time, measure completion %, time-on-task, hesitations `> 10s`, and SEQ `1–7`).
- **Major Milestones (`v2.0` / major redesign):** Run full 15-session moderated `SUS` study (`>= 90%` unassisted completion, `SUS >= 80`, no persona `< 75`).

### `M4` — Post-Launch Outcomes: Mini-HEART + Counter-Metrics (`E1` Product Evidence)
- Pick **only 2–3 scoped HEART categories per release** (Google Goals–Signals–Metrics — never all 5 at once), e.g.:
  - *Task Success / Adoption:* % completing core loop in `< 30s` (or local/opt-in event rate).
  - *Retention:* D7 / D30 return rate.
  - *Happiness:* Post-task SEQ (1–7) or store rating / 1–3★ theme share.
- **Mandatory Counter-Metric (Jakob Nielsen, Dec 2026):** Pair every target metric with a counter-metric that exposes gaming (e.g., *Paywall conversion* paired with *Day-1 uninstalls / 1–2★ paywall complaints*; *1–2 tap speed* paired with *Undo/error rate*).
- **Monthly Ratchet:** Triage real 1–3★ reviews & crashes once a month and lock recurring bug/UX classes into `G1`/`L5`.

---

## 3. Unified 8-Dimension Usability Rubric & Anti-Goodhart Gates

One shared weighting across **all** apps in the factory (`0–10` per dimension → `0–100%`):

| # | Dimension | Weight | Primary Verification Signals |
| :-: | :--- | :-: | :--- |
| **1** | **Flow Efficiency & Tap Budget** | **16%** | Core loop `<= 2` taps, zero dead ends, flat IA (`<= 3` levels), clean back/home exits |
| **2** | **Visual Hierarchy, 3-Sec Comprehension & Cognitive Load** | **15%** | 1 primary CTA, `<= 14` controls in viewport, 0 duplicate labels, Anti-Pill-Wall, above-the-fold clarity |
| **3** | **Layout Stability & Responsive Reflow** | **15%** | 0 overflows/clips/crushed text, `0.0 px` CLS & scroll-jump across `360×800`, `2.0x`, long locales & RTL |
| **4** | **Touch Ergonomics, Contrast & Accessibility** | **16%** | `>= 44 dp` targets, `>= 8 dp` gaps, WCAG 2.2 AA (`4.5:1 / 3.0:1`) Light & Dark, tooltips & `Semantics` |
| **5** | **Spatial Proximity, MECE & Component Grammar** | **12%** | Sticky list controls touching target, 4-Question MECE, `K1–K3`/`B1–B3`, 0 Sheet-on-Sheet, `0 selected` bar |
| **6** | **System Status, Error Recovery & Safe Escape** | **10%** | Skeletons, 5s Undo, `PopScope`, input preservation on error, graceful offline/empty states |
| **7** | **Copy, Data Trust & Localization** | **8%** | Plain human copy, 0 jargon, 100% l10n coverage, honest charts & price coverage (`X of Y`), cognitive clarity |
| **8** | **Motion, Haptics & Native OS Feel** | **8%** | Optimistic UI, 4-tier haptics, 60/120 fps, reduced motion, native back/share/Dynamic Type idioms |

### Gates & Paired Counter-Metrics

| Method | Go Gate | Mandatory Counter-Metric |
| :--- | :--- | :--- |
| **`M1` Automated (`L1–L5`)** | `0` analyzer issues · `100%` guards · UI-Audit **`>= 95%`, `0` S4/S3** · `6–8` Maestro flows green | `M3` Guerrilla-5 task completion `>= 80%` |
| **`M2` AI Leads** | Blind-Find `< 9.0` ceiling respected · Analyst **`>= 80/100`**, `0 CLONE_RISK` | `3` unresolved human uncertainties emitted (no `0`-finding sign-offs) |
| **`M3` Guerrilla-5** | `>= 80%` unassisted completion (`100%` on core TTFV `< 30s`) · **SEQ `>= 5.5/7`** | Error/Undo rate & hesitations `> 10s` |
| **`M4` Mini-HEART** | `2–3` scoped release goals above baseline | `1` counter-metric per goal (e.g., D1 uninstalls / 1–2★ complaint share) |

---

## 4. Realistic Solo Founder + AI Cadence

| Event | What Runs | Budget (Human / AI) |
| :--- | :--- | :---: |
| **Daily PR / UI Edit** | `M1` (`fast_check.sh` + scoped UI-audit + `0`-vision Before\|After PNG diff) | `0–2 min` / `1 min` |
| **Major New Feature** | Pre-Code Journey Blueprint → `M1` → `M2` scoped Blind-Find (`E2` Leads) | `10 min` / `15 min` |
| **New App (Phase 0)** | Review Mining + Anti-Clone + clickable HTML prototype with **3–5 real users** | `1.5–2 hrs` / `20 min` |
| **Public Release (`v1.x`)** | Full `M1` Release Shield + `M2` (Analyst + Blind-Find) + **`M3` Guerrilla-5** on real build | `2.5 hrs` / `30 min` |
| **Major Milestone (`v2.0`)** | Release pack + full `15`-session moderated `SUS` (`>= 80`) | `1–2 days` |
| **Post-Launch Monthly** | `M4` Mini-HEART (`2–3` metrics + counter-metric) + 1–3★ triage → Top-Down Ratchet | `45 min/mo` / `15 min` |

---

## 5. Multi-Repo Governance (Single Source of Truth)

- **`consumer-app-factory` owns** `docs/ux/01_principles.md`, `02_design_spec_and_guardrails.md`, `03_evaluation_playbook.md`, `design_tokens.json`, `usability_rubric.md`, `external_analyst_framework.md`, and `design_system.md`.
- **Each app repo owns only** a lean `docs/ux/app_ux_profile.md` (see [`app_ux_profile.template.md`](app_ux_profile.template.md)) defining its App Archetype, brand accents, domain anti-bias lens, and current Mini-HEART goals.
- Sync shared UX docs mechanically via `python3 tool/sync_all_repos.py --include-ux --verify` (or `--check-ux` in CI) — zero manual copy-paste drift.

---

## 6. Standardized v2.0 Analysis & Result Template (`R1–R6` + `E1–E3`)

Every UX audit, walkthrough, or release review outputs results split by **Evidence Tier** (`E1` Observed Fact/Real User > `E2` AI Lead/Hypothesis > `E3` Taste/Preference), **Severity (`R1`)**, **Root Cause (`R2`)**, **Scope (`R4`)**, **ICE + Ratchet (`R5`)**, and **95/5 Ownership (`R6`)**:

```markdown
# UX Analysis Result — [App / Feature] (YYYY-MM-DD · Profile: Editorial | Dense Utility | Habit)

## 1. 4-Lens Scorecard & Counter-Metrics
| Lens | Evidence | Score / Status | Gate | Counter-Metric | Verdict |
| :--- | :---: | :---: | :---: | :--- | :---: |
| **M1 Automated (`L1–L5`)** | `E1` | XX.X% (0 S4/S3 · X/X Maestro) | >= 95%, 0 S4/S3 | Guerrilla-5 completion: XX% | PASS/FAIL |
| **M2 AI Leads** (Blind-Find + Analyst) | `E2` | Analyst XX/100 · 0 CLONE_RISK | >= 80, 0 CLONE_RISK | 3 human uncertainties listed | PASS/FAIL |
| **M3 Real Users** (Guerrilla-5) | `E1` | XX% completed · SEQ X.X/7 | >= 80% · SEQ >= 5.5 | Error/hesitation rate: XX% | PASS/FAIL |
| **M4 Post-Launch** (Mini-HEART) | `E1` | [2–3 scoped metrics vs baseline] | Above target | [Paired counter-metric] | PASS/FAIL |

## 2. Findings Split by Evidence, Severity & Root Cause (R1–R3)
| ID | Evidence (`E1/E2/E3`) | Severity (`S4–S1`) | Scale (`A3`) | Root Cause (`R2`) | Violated Principle / Guardrail #1–18 | Observation |
| :-: | :-: | :-: | :--- | :--- | :--- | :--- |
| F1 | `E1` (Guerrilla-5) | S3 | Flow | Spatial/Proximity | Guardrail #6 | ... |
| F2 | `E2` (AI Blind-Find) | S2 | Screen | Copy/Trust | Principle #5 | *Verify in M3* |

## 3. Decision & Ratchet Matrix (R4–R6)
| ID | Scope (`R4`) | Bucket & ICE (`R5`) | Ratchet Destination (`A6`: G1–G3) | Owner (`R6`) | Next Action |
| :-: | :--- | :--- | :--- | :---: | :--- |
| F1 | Factory (`consumer-app-factory`) | Quick Win (ICE 36) | UI fix + New `G1` CI guard | Agent (95%) | ... |

## 4. Mandatory 3 Unresolved Human Uncertainties (Feed Directly Into Next M3 Guerrilla-5)
1. ...
2. ...
3. ...

## 5. Open Human Decisions (The 5%)
1. [Strategy / brand taste / paywall trade-off]
```
