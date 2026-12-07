# Architecture Decision Records (3-Gate Discipline)

Write a new ADR (`docs/adr/NNNN-<slug>.md`, target `<= 25 lines`) **only** when a decision passes all 3 gates:

1. **Hard to reverse** (database engine, auth provider, l10n architecture, public API contract).
2. **Cross-cutting** (impacts multiple features or CI/release infrastructure).
3. **Non-obvious trade-off** (a future engineer or agent might otherwise undo it).

## Template
```markdown
# ADR-NNNN: <Title>
- **Status:** Accepted | Superseded
- **Context:** 2–3 lines explaining the constraint.
- **Decision:** 1–2 lines stating the chosen path.
- **Consequences:** Key trade-offs and enforcement guard (if any).
```
