# Stokko

**Live aktiekurser, tidsperspektiv-baseret vurderingsmotor og risikofri papirhandel (iOS & Android / Flutter).**

Built with the **Consumer App Factory** (`pack-investing-signals` + `pack-finance-budget`).

## Funktioner (Features)

1. **Gratis Live Kurs-API'er (Multi-Provider Chain):**
   - **Yahoo Finance Chart API** *(Standard, 0 kr. & ingen API-nøgle)*: Live/15m-forsinkede kurser + 6 mdr. OHLCV-historik for både **danske C25-aktier** (`NOVO-B.CO`, `DSV.CO`, `MAERSK-B.CO`, `ORSTED.CO`, `CARL-B.CO`, `VWS.CO`), **US Tech** (`NVDA`, `AAPL`, `MSFT`, `GOOGL`, `AMZN`, `META`, `TSLA`) og **ETF'er** (`SPY`, `QQQ`, `VWCE.DE`) — plus opslag af **enhver valgfri ticker**.
   - **Finnhub.io** *(Valgfri gratis nøgle i Indstillinger — 60 kald/min)*: Real-time amerikanske aktiekurser.
   - **Twelve Data** *(Valgfri gratis nøgle i Indstillinger — 800 kald/dag)*: Globale aktier & ETF'er.
   - **Stooq.com CSV** *(Automatisk fallback uden nøgle)*: Dagskurser og historik.
   - **Frankfurter / ECB FX API** *(Automatisk, ingen nøgle)*: Live valutakurser (`DKK`, `USD`, `EUR`).
   - **Offline Snapshot**: Deterministisk offline-fallback med tydelig datakilde-badge.
2. **Tidsperspektiv-baseret Vurderingsmotor (`lib/core/domain/signal_engine.dart`):**
   - 100% deterministisk kvantitativ motor (`0–100` score + `Stærkt køb` / `Købssignal` / `Hold` / `Reducer` / `Salgssignal`).
   - Skift mellem **Kort sigt (1–4 uger · RSI, EMA9/21, Bollinger)**, **Mellem sigt (3–12 mdr · SMA20/50, 3M momentum, drawdown)** og **Lang sigt (1–5+ år · P/E, vækst, udbytte, volatilitet, værdizone)**.
3. **Formue-optimering (Wealth Optimizer):**
   - Beregner en konkret prioriteret liste af foreslåede simulerede købs- og salgshandler ud fra dine nuværende kontanter, positioner, koncentrationsgrænse (`<= 25%` pr. aktie) og valgte tidsperspektiv — med 1-tryks udførelse.
4. **Realistisk Papirhandel (`lib/core/domain/paper_portfolio.dart`):**
   - Indtast din egen **fiktive startformue** i `DKK`, `USD` eller `EUR` (kan justeres eller nulstilles når som helst).
   - Handl efter antal aktier eller beløb med realistisk simuleret kurtage (`0,10%`, min. `29 kr.` / `$1`) + `0,05%` spread, **heltals øre/cent-regnskab** (GAK, realiseret & urealiseret afkast), øjeblikkelig **Fortryd**-funktion og **CSV-eksport** af hele handelsloggen.

> **Disclaimer:** Stokko er udelukkende til uddannelse og risikofri papirhandel. Alle signaler er matematiske strategiskorer — ikke licenseret investeringsrådgivning (MiFID II / SEC).

## Lokal kørsel & verifikation

```bash
flutter pub get
flutter gen-l10n
flutter analyze --fatal-infos --fatal-warnings
python3 tool/dart_static_guards.py --config app_factory.yaml --lib-dir lib
flutter test
python3 tool/score_ux_audit.py build/ui_audit/audit_report.json --min-score 95
python3 tool/pipeline_gate.py --state docs/release/pipeline_state.json
flutter run
```
