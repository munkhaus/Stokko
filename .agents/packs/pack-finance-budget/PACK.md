---
name: pack-finance-budget
category: finance
description: Domain & compliance pack for personal finance, budgeting, expense tracking, and subscription manager apps.
---
# Domain & Compliance Pack: Personal Finance & Budgeting

Activate this pack whenever `pack-finance-budget` is listed in `app_factory.yaml`.

## 1. Mandatory Domain Invariants (Lock in CI Unit Tests)
1. **Minor-Unit Integer Money Math:** Store and compute all monetary amounts in integer minor units (e.g. øre/cents) or fixed-point decimals—**never** `double` arithmetic for ledger sums or balances.
2. **Recurring Normalization:** Weekly, bi-weekly, quarterly, and annual subscriptions must convert deterministically to monthly equivalents with explicit rounding rules and zero drift across leap years / month lengths (`28/29/30/31`).
3. **Export/Import Parity:** CSV/JSON backup roundtrips must preserve exact minor-unit amounts, ISO-4217 currency codes, dates, and categories.

## 2. Security & Store Compliance Gates
- **Biometric / PIN Privacy Lock:** Support optional Face ID / Touch ID / BiometricPrompt app lock and obscure sensitive financial screens in the OS app switcher.
- **Google Play Financial Features Declaration:** Complete Play Console Financial Features declaration accurately (distinguishing manual budgeting tools from lending/banking/crypto).
- **Non-Financial-Advice Disclaimer:** Explicitly state the app is a personal tracking tool and does not provide licensed financial, tax, or investment advice.
- **Zero Cleartext / Secure Storage:** Store any tokens or encryption keys exclusively in iOS Keychain / Android Keystore (`flutter_secure_storage`).
