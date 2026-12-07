# Stokko — Domain Glossary

Canonical terminology enforced across code, UI, localization (`da` / `en`), and documentation.

| English Term | Danish Term | Definition |
| :--- | :--- | :--- |
| **Total Wealth** | **Samlet formue** | Available virtual cash plus total live market value of all open simulated positions, expressed in the user's base currency (`DKK`, `USD`, or `EUR`). |
| **Fictional Starting Capital** | **Fiktiv startformue** | User-entered virtual starting amount used to benchmark total paper-trading return (`kr.` / `$` / `€` and `%`). |
| **Paper Trade** | **Simuleret handel** | A risk-free simulated Buy or Sell order executed at the latest market quote plus optional simulated brokerage fee and bid/ask slippage. No real money is involved. |
| **Average Cost Basis (GAK)** | **GAK (Gennemsnitlig anskaffelseskurs)** | Weighted average purchase price per share in integer minor units, updated deterministically on each Buy. |
| **Time Horizon** | **Tidsperspektiv** | User-selected investment horizon (`Kort sigt` 1–4 weeks, `Mellem sigt` 3–12 months, `Lang sigt` 1–5+ years) that dynamically re-weights the quantitative signal engine. |
| **Strategy Signal** | **Strategisignal** | A deterministic `0–100` quantitative score (`Stærkt købssignal`, `Købssignal`, `Hold / Afvent`, `Reducer`, `Salgssignal`) computed purely from technical & valuation factors. Educational decision-support, never licensed financial advice. |
| **Wealth Optimizer** | **Formue-optimering** | Deterministic "What-If" trade plan ranking suggested buys and trims based on horizon score, available cash, and max single-stock concentration limits (`<= 25%`). |
| **Simulated Brokerage Fee** | **Simuleret kurtage** | Configurable simulated transaction fee (default `0.10%`, minimum `29 DKK` / `$1`, or `0%` zero-commission mode) deducted in minor units on every simulated fill. |
| **Realized P&L** | **Realiseret gevinst/tab** | Locked-in profit or loss in minor units when shares are sold, net of simulated brokerage fees. |
| **Unrealized P&L** | **Urealiseret gevinst/tab** | Live mark-to-market gain or loss on currently held shares relative to GAK cost basis. |
| **Data Freshness Badge** | **Datakilde-badge** | Visible attribution on every quote showing provider and freshness (e.g., `Yahoo Finance · 15m`, `Finnhub · Live`, or `Offline Snapshot`). |
