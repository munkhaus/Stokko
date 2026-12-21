# 01 — Consumer App Design Principles (Layer 1: Timeless Why)

> **Single Source of Truth (SSoT) — Layer 1 of 3.**  
> This document contains **only timeless product & UX principles** (zero pixel numbers, zero Flutter widget names, zero test commands).  
> - Concrete tokens, density profiles & 18 negative guardrails → [`02_design_spec_and_guardrails.md`](02_design_spec_and_guardrails.md)  
> - Evaluation methods (`M1–M4`), unified rubric, Guerrilla-5, Mini-HEART & result template → [`03_evaluation_playbook.md`](03_evaluation_playbook.md)

---

## The 7 Non-Negotiable Usability Principles

1. **One Clear Job per Screen (< 3-Second Rule):** A first-time user must understand the screen's purpose and its single unmistakable primary action in under 3 seconds.
2. **Short Core Journeys (1–2 Taps):** High-frequency user loops must complete without multi-step wizards, intermediate detours, or repetitive confirmation popups.
3. **The App Does the Work (Smart Defaults & Automation):** Remember context, pre-fill known values, and minimize manual typing and configuration.
4. **Progressive Disclosure in Context:** Keep the 80% path immediately visible and fold `< 15%` power controls inline where they belong — never dump features into catch-all top-bar drawers.
5. **Zero Duplicates & Plain Human Copy:** Show every metric and action once per screen using everyday human language, honest visual feedback, and zero technical jargon.
6. **Visible Status, Calm & Safe Escape:** Communicate progress clearly during waits, preserve user input on error, and always provide instant recovery (Undo or Back) without data loss.
7. **One-Handed Ergonomics & Inclusive Access:** Place primary actions in the lower thumb zone and guarantee comfortable tap sizes, contrast, dynamic text reflow, motion sensitivity, and directional (RTL) safety for every user.

---

## The 3 Structural & Product Strategy Principles

8. **Spatial Proximity & State Continuity (Gestalt):** Controls must physically touch the content they govern — never sit stranded across unrelated summary cards — and mode transitions (`Browse ↔ Select ↔ Search`) must feel calm and continuous without layout jumps or dead states.
9. **Perspectives as Filters, Not Locking User Profiles:** Real users are hybrids across sessions. Express different mindsets (e.g., browser, organizer, power user, investor) through direct, transparent views and filters — never global mode switches that silently hide data or alter settings.
10. **Anti-Clone Wedge, Privacy & Honest Value Exchange:** Never ship a generic me-too clone. Every app must deliver unmistakable new value across at least two differentiation pillars (`price_fairness`, `creative_composition`, `friction_killer`, `craft_and_taste`, `privacy_and_trust`), avoid dark patterns and bloat gamification, and earn trust with transparent pricing, data ownership, and honest presentation of uncertainty.
