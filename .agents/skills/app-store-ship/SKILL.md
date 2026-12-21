---
name: app-store-ship
description: End-to-end store submission preparation, localized metadata & screenshot generation, CI release tagging, crash symbolication hotfixes, and HUMAN_LAUNCH_HANDOFF.md generation.
---
# App Store Ship & Crash Hotfix (Phase 5)

Package the verified app for Apple App Store and Google Play submission, handle post-launch crash symbolication, and produce the exact human-only handoff checklist.

## Workflow

### 1. Pre-Ship Verification Gate
- Confirm `python3 tool/validate_factory_config.py --config app_factory.yaml` passes.
- Confirm `python3 tool/readiness_status.py --state docs/release/readiness_state.json` reports `TARGET_MET` (or `BLOCKED_EXTERNAL` with 0 solvable P0s).
- Confirm all `l10n.locales` have synced `fastlane/metadata/` titles, subtitles, descriptions, keywords, and changelogs.

### 2. Generate Store Assets & Human Handoff
- Run the localized device-framed screenshot generator (if configured in `test/benchmarks/store_screenshots_generator_test.dart`).
- Regenerate the tailored human launch checklist (including `M3` **Guerrilla-5** tasks from the 3 unresolved human uncertainties and `M4` **Mini-HEART** + Counter-Metrics per [`docs/ux/03_evaluation_playbook.md`](../../../docs/ux/03_evaluation_playbook.md)):
  ```bash
  python3 tool/generate_handoff.py --config app_factory.yaml --output docs/HUMAN_LAUNCH_HANDOFF.md
  ```
- Never embed personal account IDs, Team IDs, or personal device names inside skills—read secrets strictly from CI environment variables / GitHub Secrets.

### 3. Release Build & Crash Symbolication
- Trigger `.github/workflows/release.yml` via semver tag (`vX.Y.Z+N`) or workflow dispatch.
- Ensure `--obfuscate --split-debug-info` symbols (Dart, Android R8 mapping, iOS dSYMs) are archived to the GitHub Release.
- **SEV-1/SEV-2 Hotfix:** Download matching release symbols, symbolicate the stack trace (`flutter symbolize`), prove the crash with a failing unit/widget test, ship a minimal `hotfix/<version>` PR, and cut a patch tag.
- **Post-Launch Monthly Ratchet (`M4`):** Review the `2–3` Mini-HEART metrics + counter-metric and 1–3★ user reviews, locking recurring UX/bug classes into `G1` CI guards or `L5` Maestro flows.

## Output Contract
1. **Release Artifact Summary:** Version/build, locales synced, screenshot count, legal URLs verified.
2. **CI Release Command / Tag** ready to trigger.
3. **Human-Only Handoff Pointer:** Link to `docs/HUMAN_LAUNCH_HANDOFF.md` summarizing the remaining 5% Apple/Google console steps, `M3` Guerrilla-5 tasks, and `M4` Mini-HEART check.
