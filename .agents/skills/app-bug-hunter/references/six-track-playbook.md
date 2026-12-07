# 6-Track Reproduce-First Bug Hunt Playbook

Each track runs in an isolated read-only research subagent and returns JSON findings `{id, severity, file, line, symptom, root_cause, reproduction_steps}`.

## Track 1 — Domain Math & Units
- Check floating-point money/macro/unit drift, division by zero, negative quantities, timezone/DST midnight boundaries, and locale decimal separators (`,` vs `.`).

## Track 2 — Persistence, Concurrency & Migrations
- Check unawaited writes, concurrent double-tap submissions, missing SQLite transactions, schema migration gaps, and export/import roundtrip fidelity.

## Track 3 — Active Domain Pack Invariants
- Cross-check every invariant in `.agents/packs/*/PACK.md` against `lib/core/domain/` and `lib/features/`.

## Track 4 — UI-to-State Lifecycle
- Check `setState`/provider updates after dispose, stale cached lists after edits, lost form input on orientation/keyboard change, and broken Undo actions.

## Track 5 — Offline, Auth & Billing Resilience
- Check airplane-mode launch, 401/429/500 API responses, expired subscription cache, interrupted purchases, and account-deletion cleanup completeness.

## Track 6 — Native Android/iOS ↔ Dart Contracts
- Compare `AndroidManifest.xml`, `Info.plist`, `PrivacyInfo.xcprivacy`, and platform channel names/payloads against Dart call sites.
