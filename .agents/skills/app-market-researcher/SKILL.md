---
name: app-market-researcher
description: Phase 0 evidence-based market, competitor 1-2 star review mining, pricing gap, API/unit-economics, and category regulatory research. Activate before app-discovery-and-spec to ground every new consumer app in real user pain points and anti-clone opportunities.
---
# App Market Researcher (Phase 0 — Pre-Discovery)

Gather real-world market evidence *before* locking product scope so the app never becomes a generic clone and solves verified user frustrations.

## Inputs
- Raw user app idea, target region/language, and category.

## Workflow

### 1. Competitor & 1–2★ Review Mining
- Identify the **top 3–5 incumbents** on Apple App Store & Google Play in the target category.
- Extract the **top 5 recurring user complaints** from 1–2★ reviews and community forums (e.g. ads, predatory paywalls, forced logins, slow entry, AI-slop output, missing local/EU data).

### 2. Pricing & Willingness-to-Pay Map
- Document exact incumbent pricing tiers (monthly, yearly, lifetime, free-tier traps).
- Identify a concrete **price/fairness gap** or transparent packaging opportunity.

### 3. API, Data & Unit-Economics Feasibility
- Identify concrete data APIs, on-device models, or backend services needed (e.g. OpenFoodFacts, Polygon/Yahoo Finance, image/TTS APIs).
- Estimate rough **variable cost per active user / month** so Pro pricing guarantees positive unit margin.

### 4. Category Regulatory & Store Policy Scan
- Flag mandatory Apple/Google/EU rules for this category (e.g. MiFID II / SEC, GDPR Art. 9 Health, COPPA/Parental Gate, EU AI Act, Apple 5.1.1(v) Account Deletion).

### 5. Write `docs/market_research.md`
Persist structured findings with concrete sources so `app-discovery-and-spec` can cite them directly.

## Output Contract
1. **Top 5 Verified User Pain Points** (with incumbent names).
2. **Pricing Landscape & Fairness Gap.**
3. **API / Data Stack & Unit-Economics Estimate.**
4. **3 Evidence-Backed `differentiation:` Proposals** ready to hand off to `app-discovery-and-spec`.
