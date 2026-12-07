#!/usr/bin/env python3
"""Generate a tailored HUMAN_LAUNCH_HANDOFF.md from app_factory.yaml.

Separates the 95% agent-automated deliverables from the 5% Apple/Google-mandated
human actions (developer accounts, DUNS/Trader status, IAP provisioning, legal sign-off).
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from validate_factory_config import load_yaml_file


def build_handoff_markdown(cfg: dict) -> str:
    app = cfg["app"]
    arch = cfg["architecture"]
    packs = set(cfg.get("packs", []))
    locales = ", ".join(cfg["l10n"]["locales"])

    lines: list[str] = [
        f"# Human Launch Handoff — {app['name']} (`{app['slug']}`)",
        "",
        f"> **Bundle IDs:** iOS `{app['bundle_id_ios']}` · Android `{app['bundle_id_android']}`  ",
        f"> **Category:** `{app['category']}` · **Stage:** `{app['stage']}` · **Locales:** `{locales}`",
        "",
        "## 1. Automated by Consumer App Factory (Already Done / CI-Enforced)",
        "- Feature-First Flutter codebase + pure-Dart domain invariants + offline unit/widget tests.",
        "- Static analysis (`--fatal-infos --fatal-warnings`), CI guard suite, and multi-profile headless UI audit.",
        "- `gen-l10n` ARB localization sync, Fastlane metadata structure, Privacy/Terms HTML pages, and obfuscated release workflow with symbol archiving.",
        "",
        "## 2. Mandatory Human-Only Steps (The Final 5%)",
        "",
        "### A. Apple App Store Connect & Google Play Console",
        f"1. **Create App Records:** Register `{app['bundle_id_ios']}` in App Store Connect and `{app['bundle_id_android']}` in Google Play Console.",
        "2. **Developer Verification:** Complete Apple Developer enrollment, EU DSA Trader status disclosure, US Tax (W-8BEN/W-9), and Google Play identity verification.",
        "3. **Signing & CI Secrets:** Configure GitHub Actions secrets (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `PLAY_SERVICE_ACCOUNT_JSON`).",
        "4. **Google Play Closed Testing (Personal Accounts):** Complete 12-tester / 14-day closed testing requirement if using a personal Google Play account.",
        "",
    ]

    if arch.get("monetization") != "free":
        lines.extend(
            [
                f"### B. Monetization (`{arch['monetization']}`)",
                "- Create matching subscription/IAP product IDs in App Store Connect, Google Play Console, and RevenueCat.",
                "- Verify Sandbox StoreKit 2 + Play Billing purchase, cancellation, and **Restore Purchases** on physical devices.",
                "",
            ]
        )

    if arch.get("auth") != "none":
        lines.extend(
            [
                f"### C. Authentication & Account Deletion (`{arch['auth']}`)",
                "- Configure Sign in with Apple capability + OAuth client IDs for iOS & Android.",
                f"- Verify live web Account Deletion URL (`{app['website_url'].rstrip('/')}/delete-account`) and in-app Account Deletion flow (Apple 5.1.1(v) & Google Play policy).",
                "",
            ]
        )

    if "pack-health-nutrition" in packs:
        lines.extend(
            [
                "### D. Health & Nutrition Compliance (`pack-health-nutrition`)",
                "- Enable HealthKit entitlement in Apple Developer Portal and declare Health Connect scopes in Google Play Console.",
                "- Review GDPR Article 9 health-data consent text and Medical / SaMD non-advice disclaimer with legal counsel.",
                "",
            ]
        )

    if "pack-ai-vision" in packs or arch.get("ai_features"):
        lines.extend(
            [
                "### E. AI / Vision Backend Proxy (`pack-ai-vision`)",
                "- Provision server-side AI proxy secrets (never in the mobile binary) and set hard monthly spend alerts + per-user rate limits.",
                "- Verify Privacy Policy discloses third-party AI image/text processing and retention policy.",
                "",
            ]
        )

    if "pack-finance-budget" in packs:
        lines.extend(
            [
                "### F. Finance Compliance (`pack-finance-budget`)",
                "- Complete Google Play Console Financial Features declaration (manual personal budgeting tool).",
                "- Verify Face ID / BiometricPrompt lock on physical iOS and Android devices.",
                "",
            ]
        )

    if "pack-investing-signals" in packs:
        lines.extend(
            [
                "### G. Investing & Market Signals Regulatory Gate (`pack-investing-signals`)",
                "- Confirm with legal counsel that all strategy signals & risk alerts stay strictly within non-fiduciary decision-support boundaries (EU MiFID II / US SEC / Apple 3.2.1).",
                "- Verify commercial redistribution rights for market-data feeds (e.g. Polygon/Yahoo/Finnhub) and visible delay/source badges.",
                "",
            ]
        )

    if "pack-creative-media" in packs:
        lines.extend(
            [
                "### H. Creative Media & Generative Unit Economics (`pack-creative-media`)",
                "- Verify per-book image + TTS generation cost caps on server proxy so Pro tier maintains positive unit margin.",
                "- Spot-check 2 full generated books for character consistency, zero AI-slop artifacts, and 300-DPI PDF print margins.",
                "",
            ]
        )

    if "pack-kids-family" in packs:
        lines.extend(
            [
                "### I. Kids & Family Compliance (`pack-kids-family`)",
                "- Verify randomized Parental Gate blocks all IAP, external links, and account settings.",
                "- Confirm zero behavioral tracking/ads and complete Apple Kids / Google Play Families declarations.",
                "",
            ]
        )

    lines.extend(
        [
            "### Final 10-Minute Physical Device Gate (`agent:manual-only`)",
            "- Install release-signed build on 1 physical iPhone and 1 physical Android device.",
            "- Verify cold start, core user loop, VoiceOver/TalkBack navigation, dark/light mode, and offline airplane-mode launch.",
            f"- Confirm live HTTPS legal pages: `{app['website_url'].rstrip('/')}/privacy.html` and `{app['website_url'].rstrip('/')}/terms.html`.",
            "",
        ]
    )
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate HUMAN_LAUNCH_HANDOFF.md from app_factory.yaml.")
    parser.add_argument("--config", default="app_factory.yaml", help="Path to app_factory.yaml")
    parser.add_argument("--output", default="docs/HUMAN_LAUNCH_HANDOFF.md", help="Output markdown path")
    args = parser.parse_args()

    cfg = load_yaml_file(Path(args.config))
    out_path = Path(args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(build_handoff_markdown(cfg), encoding="utf-8")
    print(f"[generate_handoff] wrote {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
