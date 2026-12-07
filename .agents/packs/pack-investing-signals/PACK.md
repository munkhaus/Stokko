---
name: pack-investing-signals
category: finance
description: Portfolio tracking, deterministic financial math, numeric-grounding anti-hallucination guard, and MiFID II / SEC / Store compliance-by-design for stock analysis & portfolio coaching apps.
---
# Domain & Compliance Pack: Investing, Portfolio Analytics & Market Signals

Activate this pack whenever `pack-investing-signals` is listed in `app_factory.yaml` (e.g. stock analyst, portfolio tracker, ETF rebalancing coach).

## 1. Regulatory & Store Compliance-by-Design (CRITICAL — MiFID II / SEC / App Review)
Unlicensed personalized "Buy/Sell X stock now" financial advice is illegal in the EU (MiFID II) and US (SEC Investment Advisers Act) and causes immediate App Store / Google Play rejection.
1. **Decision-Support, Not Unlicensed Advice:** Frame all outputs as **user-configured strategy signals, risk/concentration alerts, valuation breakdowns, and "What-If" rebalancing scenarios** driven by explicit user rules—never personalized fiduciary "Buy/Sell" commands.
2. **Mandatory Prominent Disclaimers:** Display non-financial-advice and past-performance disclaimers during onboarding, on every analysis/signal screen, and in Settings & Terms.
3. **Data Freshness & Source Attribution:** Every price, P/E, dividend yield, and news summary MUST display its data provider and timestamp/delay badge (e.g. *"15 min delayed · Yahoo/Polygon"*).

## 2. Deterministic Math vs. LLM Narrative (Zero Numeric Hallucination)
1. **Pure-Dart Financial Engine (`lib/core/domain/`):** Compute cost basis (GAK / FIFO / average cost), realized/unrealized P&L, TWR/MWR returns, dividend yield, FX conversions, portfolio weights, and corporate actions (stock splits, reverse splits, spin-offs) **100% deterministically** using fixed-point/integer minor-unit arithmetic.
2. **Numeric Grounding Guard:** LLMs may **only** explain pre-computed numbers supplied in a structured read-only JSON payload. Reject or flag any LLM explanation containing financial figures not present in the grounded input payload.
3. **Audit Trail & Export:** Support full transaction-ledger CSV/JSON export for tax reporting (e.g. Danish SKAT / IRS cost-basis reconciliation).
