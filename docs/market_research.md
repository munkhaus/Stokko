# Stokko — Market, Free API & Regulatory Research (Phase 0)

## 1. Free Live Stock & FX API Evaluation (2026)

Stokko uses a **multi-provider zero-cost market data architecture** so users get live quotes out-of-the-box with zero API key required, plus optional free personal API keys for real-time US ticks and higher rate limits:

| Provider | Free Tier Allowance | API Key Required? | Markets Covered | Role in Stokko |
| :--- | :--- | :--- | :--- | :--- |
| **Yahoo Finance Chart API** (`query1.finance.yahoo.com/v8/finance/chart/{symbol}`) | Free, no credit card | **No (Zero-Key)** | Global: US (NASDAQ/NYSE), Nordic/Danish C25 (`NOVO-B.CO`, `DSV.CO`, `MAERSK-B.CO`, `ORSTED.CO`, `VWS.CO`, `CARL-B.CO`), EU, ETFs | **Primary Default**: live/15m-delayed quote + 6-month daily OHLCV candles for RSI/SMA/EMA/volatility scoring |
| **Finnhub.io** (`finnhub.io/api/v1/quote`) | **60 calls/min**, `$0/mo`, WebSocket for 50 symbols | Optional free user key | US real-time quotes + global | **Optional Real-Time Upgrade** in Settings (user pastes their own free key stored locally) |
| **Twelve Data** (`api.twelvedata.com/time_series`) | **800 calls/day**, 8 calls/min, `$0/mo` | Optional free user key | 100k+ instruments, 120+ countries | **Optional Global Upgrade** in Settings for extended intraday/daily time series |
| **Stooq.com CSV** (`stooq.com/q/d/l/?s={sym}&i=d`) | Free EOD daily OHLCV CSV | **No (Zero-Key)** | US & European equities | **Automatic Zero-Key Fallback** if Yahoo Finance is throttled |
| **Frankfurter / ECB FX API** (`api.frankfurter.app/latest`) | Unlimited free ECB reference rates | **No (Zero-Key)** | DKK, USD, EUR, GBP, SEK, NOK | **Live Currency Conversion** so users trade US & Danish stocks in a unified DKK/USD/EUR portfolio |
| **Deterministic Offline Seed Feed** | Unlimited, instant | **No** | 16 curated US + C25 + ETF instruments | **Offline / Airplane-Mode Fallback** with explicit *"Offline Snapshot"* freshness badge |

## 2. Competitor 1–2★ Review Mining & Pain Points

Across App Store & Google Play paper trading simulators (*Paper Trading Stock Simulator*, *StockSim*, *AInvest*, *Webull Paper*):
1. **Forced Registration & Upsell Walls:** Users complain about mandatory email/phone signup and `$60–$120/yr` signal subscriptions before making a single simulated trade.
2. **US-Only & Wrong Currency:** European/Danish beginners cannot simulate trades in `DKK` or trade Copenhagen C25 stocks (`NOVO-B.CO`, `DSV.CO`, `MAERSK-B.CO`) alongside US tech (`NVDA`, `AAPL`, `MSFT`).
3. **Black-Box "AI Buy" Claims Without Reasoning or Time Horizon:** Existing apps give opaque "Buy!" labels that ignore whether the user wants a 2-week swing trade or a 5-year wealth compounder.
4. **Unrealistic Fill Math & Missing GAK/Fee Tracking:** Many simulators omit brokerage fees (*kurtage*), lose local state on restart, or lack CSV ledger export.

## 3. Regulatory & Store Compliance (MiFID II / SEC / App Review)

Per `pack-investing-signals` and `pack-finance-budget`:
- **Decision-Support Framing:** All outputs are framed as **user-configured quantitative strategy signals** and **simulated What-If wealth plans** for educational paper trading—never licensed fiduciary financial advice.
- **Mandatory Prominent Disclaimers:** Displayed in Onboarding, on the Signal Engine screen, on Stock Detail / Trade screens, and in Settings & Terms.
- **Data Freshness & Source Attribution:** Every quote displays its data provider and timestamp/delay badge (e.g. *"Yahoo Finance · 15m delayed"* or *"Offline Snapshot"*).
- **100% Deterministic Integer Minor-Unit Ledger:** Cash, GAK cost basis, fees, realized & unrealized P&L are computed in integer minor units (`øre`/`cents`) via `MinorUnitMoney`—zero floating-point drift.
