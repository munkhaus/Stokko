---
name: app-discovery-and-spec
description: Phase 0 greenfield discovery, MVP cutline, interactive requirements grilling, domain GLOSSARY.md modeling, and 3-gate ADR discipline. Activate for new consumer app ideas (0-to-1) or fuzzy features before writing code.
---
# App Discovery & Specification (Phase 0)

Turn a fuzzy consumer app idea or feature request into a crisp, testable product specification before writing a single line of app code.

## Inputs
- User prompt describing the app idea, target audience, or feature.
- Optional existing `app_factory.yaml` and `GLOSSARY.md`.

## Workflow

### 1. Frontier Grilling (Max 2 Short Rounds)
Ask only high-leverage, hard-to-reverse questions:
1. **Target ICP & Core Job:** Who is the primary user and what single 10-second task brings them back daily?
2. **Architecture Trade-offs:** Local-only vs. cloud sync, auth requirement (`none` vs. `apple_google`), AI backend needed (`true`/`false`), monetization (`free`, `one_time`, `freemium_trial`, `hard_paywall_trial`).
3. **Compliance Category:** Does the app touch Health/Nutrition, Finance/Investing, Creative Media, AI/LLM, Kids, Realtime Sync, or UGC?

### 1.5. Anti-Clone & Creative Composition Gate (Non-Negotiable)
Never build a generic "me-too" clone of an existing market leader. Standard commodity features may be reused, but the **product as a whole must deliver unmistakable new value**. Before writing any spec:
1. Propose **3 creative, non-obvious product angles** that recombine capabilities in a fresh way (e.g. combining two adjacent jobs-to-be-done, radical 10× speed/simplicity, fair/transparent pricing, superior local craft/taste, or privacy-as-a-feature).
2. Lock **`differentiation:`** in `app_factory.yaml` with **at least 2 pillars** from `{price_fairness, creative_composition, friction_killer, craft_and_taste, privacy_and_trust}`, a crisp `unfair_advantage`, a `creative_combination`, and an explicit `anti_clone_boundary` (what bloated incumbent patterns we intentionally refuse to copy).

### 2. Produce `docs/product_brief.yaml` (MVP Cutline)
Lock a strict **v0.1 Walking Skeleton** cutline:
- **3–5 Core User Stories (`US-01..US-05`)** with Given/When/Then acceptance criteria and tap budgets (`<= 2 taps` for the core loop).
- **Explicitly Out of Scope for v0.1** (prevents scope creep).
- **1–2 Launch Locales** (expand to more locales only in Stage `v1.0_store_ready`).
- **3 Core Domain Invariants** to lock into CI unit tests from Day 1.

### 3. Evolve `GLOSSARY.md` & `docs/adr/`
- Record canonical domain terms, user-facing labels, and banned/ambiguous synonyms in root `GLOSSARY.md`.
- Write a lean 15-line ADR in `docs/adr/NNNN-<slug>.md` **only** when a decision passes the 3-Gate Bar: (1) hard to reverse, (2) cross-cutting across features, and (3) non-obvious trade-off.

### 4. Populate `app_factory.yaml`
Update `app_factory.yaml` with the chosen `app`, `architecture`, `packs`, `l10n`, and `ui_audit.flows`, then run:
```bash
python3 tool/validate_factory_config.py --config app_factory.yaml
```

## Output Contract
Return a structured summary containing:
1. **Product Positioning (3 lines):** ICP, Core Loop, Monetization.
2. **v0.1 Walking Skeleton Stories (`US-01..US-05`)** and explicit **Out of Scope** list.
3. **Selected Packs & Compliance Risks** (e.g., `pack-health-nutrition`, `pack-ai-vision`, Account Deletion requirement if `auth != none`).
4. **Next Action:** Hand off to `app-brand-and-scaffold`.
