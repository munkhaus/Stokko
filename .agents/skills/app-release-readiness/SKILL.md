---
name: app-release-readiness
description: 7-track Launch & Production Readiness Evaluation (SRE, Apple/Google 2026 compliance, GDPR/DSA, OWASP MASVS v2, WCAG 2.2, active Compliance Packs) with JSON-backed scorecard and bounded autonomous remediation loop (>=95%).
---
# App Release Readiness & Remediation Loop

Verify that the app is production-grade and compliant with Apple App Store, Google Play, EU regulations, security standards, and all active Compliance Packs before shipping.

## 7 Parallel Audit Tracks
Dispatch read-only research subagents across:
1. **SRE & Reliability:** Crash-free error boundaries, offline resilience, schema migrations, backup/restore, phased rollout plan (`5%→20%→50%→100%`).
2. **Apple App Store Compliance:** Xcode/iOS SDK target, `PrivacyInfo.xcprivacy` Required Reason APIs, Sign in with Apple parity (if social login exists), Guideline 5.1.1(v) in-app Account Deletion (if `auth != none`), StoreKit 2 / Restore Purchases.
3. **Google Play Compliance:** Target Android API level, 16 KB `.so` page-size alignment, Play Billing latest version, Data Safety parity, Play Account Deletion web URL (if `auth != none`).
4. **Privacy, Legal & Regional Compliance:** GDPR Art. 13 (and Art. 9 if Health data), EU DSA trader disclosure, live HTTPS Privacy/Terms/Support pages, age rating accuracy.
5. **Security (OWASP MASVS v2):** Zero embedded secrets/API keys, HTTPS/TLS only, obfuscation & symbol archiving, secure token storage, biometric lock where required.
6. **Accessibility (WCAG 2.2 AA / EAA):** Contrast ratios (Light & Dark), `>= 44 dp` targets, `2.0x` text scale reflow, screen-reader labels, reduced motion.
7. **Active Compliance & Domain Packs:** Verify every mandatory gate in `.agents/packs/*/PACK.md` listed under `app_factory.yaml -> packs`.

## Structured Control Plane & Remediation Loop
- Record dimension scores and blockers in **`docs/release/readiness_state.json`** (never rely on brittle Markdown scraping).
- Evaluate convergence deterministically:
  ```bash
  python3 tool/readiness_status.py --state docs/release/readiness_state.json --render-md docs/release/readiness_report.md
  ```
- **Remediation Loop:** If status is `CONTINUE`, run parallel feature/fix waves (max **5 retries** circuit breaker), skipping `agent:manual-only` items and flagging `risk:high` PRs for human merge, until **solvable readiness >= 95% and 0 open solvable P0 blockers**.

## Output Contract
1. **Go / Conditional Go / No-Go Verdict** + `readiness_status.py` exit status (`TARGET_MET`, `CONTINUE`, `BLOCKED_EXTERNAL`, `MAX_RETRIES_EXCEEDED`).
2. **12-Dimension Scorecard** (from `docs/release/readiness_state.json`).
3. **Open Solvable P0/P1 Blockers** vs. **External / Human-Only Items** (`agent:manual-only`).
