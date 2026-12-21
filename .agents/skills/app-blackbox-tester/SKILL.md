---
name: app-blackbox-tester
description: Firewalled machine-driven black-box end-user testing skill (Explore -> Lock). Drives compiled Android/iOS builds via Maestro & Flutter Semantics Tree without reading source code, logs human-style UX/functional findings, and converts confirmed flows/bugs into deterministic Maestro YAML regression tests.
---

# App Black-Box Tester (`app-blackbox-tester`)

Replaces repetitive manual black-box QA with a **two-layer machine-driven workflow** that tests the compiled app the exact way an end-user tester does:

1. **Layer A — Deterministic Black-Box E2E (`maestro/flows/*.yaml`):** Fast, repeatable YAML flows running externally against the real compiled APK/IPA via Flutter's **Semantics Tree** (`Semantics(identifier: ...)`). Zero `pubspec.yaml` instrumentation.
2. **Layer B — Autonomous AI End-User Explorer (Firewalled):** An agent that receives *only* a natural-language user task (e.g. `docs/release/test_guide/opgaver/QA-*.md` or a user story), sees **only the rendered screenshot + Semantics/accessibility hierarchy**, and navigates the live app with a bounded step budget.

---

## Strict Firewall Rules (Non-Negotiable during Exploration)

When operating in **Explorer Mode** (acting as an end-user tester):
- **DO NOT read `lib/`, `test/`, or backend source code** to guess how a screen works.
- **ONLY observe:**
  1. The current screenshot (`build/blackbox_e2e/step_NN.png`), and
  2. The OS accessibility / Flutter Semantics hierarchy (`maestro hierarchy` or `adb exec-out uiautomator dump`).
- **Bound every crawl:** max `30` actions per QA task, `10 min` timeout, test/staging data only (`clearState: true` when starting a fresh-user scenario).
- **Findings are leads, not verdicts:** Separate confirmed crashes/broken flows from subjective UX friction, and lock every confirmed regression into a deterministic Maestro `.yaml` flow.

---

## Step-by-Step Procedure

### 1. Resolve App Identity from `app_factory.yaml`
Never hardcode an app ID. Read `app.bundle_id` (or `app.android_package` / `app.ios_bundle_id`) from root `app_factory.yaml`.

### 2. Run Deterministic Baseline (`tool/run_blackbox_maestro.sh`)
```bash
bash tool/run_blackbox_maestro.sh
```
Or target a single flow/tag:
```bash
bash tool/run_blackbox_maestro.sh --tag smoke
bash tool/run_blackbox_maestro.sh --flow qa01
```

### 3. Plan & Run an Exploratory End-User Mission (`tool/ai_blackbox_runner.py`)
Convert any natural-language QA markdown file (e.g. `QA-01..QA-19.md`) into a structured black-box mission:
```bash
python3 tool/ai_blackbox_runner.py plan \
  --task docs/release/test_guide/opgaver/QA-05_udforsk_og_manuel_soegning.md \
  --out build/blackbox_e2e/missions/qa05_mission.json
```

Capture live screen state (screenshot + accessibility hierarchy) on a running emulator/device:
```bash
python3 tool/ai_blackbox_runner.py capture \
  --out build/blackbox_e2e/session_qa05 \
  --step 1
```

### 4. End-User Evaluation Taxonomy
During exploration, record every friction point or defect with severity and human QA tag:

| Tag | Meaning | Action |
| :--- | :--- | :--- |
| `crash` (S4 — Blocker) | App exits, freezes, blank screen, or loses persisted data on restart | Must fix + lock in Maestro YAML |
| `broken` (S3 — Critical) | Button, navigation, filter, or flow does not work | Must fix + lock in Maestro YAML |
| `confusing` / `hidden` (S2) | End user cannot tell what to tap next or key action is buried | Log UX improvement |
| `layout` / `l10n` (S2) | Clipped text, overlap, wrong language leak, unreadable contrast | Log UX/l10n defect |

### 5. Close the Loop — Explore → Lock
Once a mission completes or reproduces a defect, compile the recorded step trace into a permanent deterministic Maestro YAML flow:
```bash
python3 tool/ai_blackbox_runner.py emit-flow \
  --trace build/blackbox_e2e/session_qa05/trace.json \
  --out maestro/flows/qa05_explore_and_search.yaml
```
Then run the pure-Dart contract guard to verify all referenced `id:` selectors exist as `Semantics(identifier: ...)` in `lib/`:
```bash
dart test test/guards/blackbox_semantics_contract_guard_test.dart
```

---

## Flutter Semantics Contract (`Semantics(identifier: ...)`)

Flutter renders to a canvas, so `Key('...')` is **invisible** to Maestro, UIAutomator, XCUITest, and external AI testers.
- Every primary CTA, bottom nav tab, search field, and game/mode switcher MUST expose a locale-independent `Semantics(identifier: '...')`.
- Prefer `id:` selectors in Maestro YAML flows so the exact same flow passes across all localized languages.

## Output Contract
1. **Black-Box Run Summary (`E1` Technical Evidence):** Passed/failed Maestro flows (`6–8` core flows) and exploratory mission step trace.
2. **Defects & Friction Findings:** Tagged (`crash`/`broken`/`confusing`/`layout`) with screenshot + Semantics hierarchy evidence.
3. **Locked Regression Artifacts:** Emitted `maestro/flows/*.yaml` files and `blackbox_semantics_contract_guard_test.dart` pass status.
