---
name: app-verify-and-audit
description: Single front-door for ALL automated analyses, health checks, PR code reviews, and All-in-One evaluations driven by tool/analyses_manifest.json and tool/run_analyses.py.
---
# App Verify & Audit (Single Front-Door)

One entry point for deterministic health checks, PR code reviews, and full multi-track evaluations. Never run raw logs sequentially in one context; read structured JSON summaries and delegate qualitative tracks to parallel read-only research subagents.

## Profiles (`tool/run_analyses.py`)

| Shortcut | Command | Scope |
| :--- | :--- | :--- |
| **Quick Health** | `python3 tool/run_analyses.py --profile fast` | Config/skill validation, static analyze, CI guards, domain invariants |
| **Standard Technical** | `python3 tool/run_analyses.py --profile standard` | + Full offline test suite, critical coverage ratchet, headless UI matrix |
| **Full / Release 360°** | `python3 tool/run_analyses.py --profile full` | + Dependency CVE/size audit, live contract checks, parallel qualitative tracks |
| **PR Code Review** | `bash tool/fast_check.sh` + read-only diff review | Architecture, lifecycle/memory safety, l10n, UX craft, pack compliance |

## PR Code Review Checklist (Read-Only Subagent)
1. **Lifecycle & Memory:** Every `TextEditingController`, `AnimationController`, `StreamSubscription`, and `FocusNode` is disposed; `mounted` checked after every `await`.
2. **Architecture:** Feature-First isolation (`lib/core/domain/` has zero Flutter/DB imports); no raw `Navigator.push` or `ScaffoldMessenger.showSnackBar` bypasses if canonical helpers exist.
3. **Security & Compliance:** Zero embedded secrets/API keys, zero cleartext `http://`, active pack rules satisfied.
4. **UX & L10n:** `>= 44 dp` targets, WCAG contrast, `gen-l10n` ARB parity, `GLOSSARY.md` compliance.

## Output Contract
Always return a concise structured report:
1. **Overall Status:** `PASS` / `WARN` / `FAIL` (with delta vs. previous `summary.json` if available).
2. **Prioritized Findings (`P0` / `P1` / `P2`):** Deduplicated with exact `file:line` references and concrete fixes.
3. **Single Clear Next Step:** Offer to fix top findings on a branch or sync GitHub Issues.
