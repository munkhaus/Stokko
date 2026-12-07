#!/usr/bin/env python3
"""Deterministic 8-Gate End-to-End Pipeline Evaluator for App Factory Autopilot.

Verifies all 8 consumer-grade store-readiness parameters before allowing the
autopilot to declare an app ready for the final 5% Human Launch Handoff.
Exit codes: 0 = READY_FOR_HUMAN_HANDOFF, 1 = CONTINUE (gates remaining).
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any


def evaluate_pipeline(state: dict[str, Any]) -> dict[str, Any]:
    gates = [
        {
            "id": "1_discovery_and_differentiation",
            "passed": bool(state.get("concept_approved")) and int(state.get("differentiation_pillars", 0)) >= 2,
            "detail": f"approved={state.get('concept_approved')}, pillars={state.get('differentiation_pillars', 0)}",
        },
        {
            "id": "2_static_quality_and_guards",
            "passed": int(state.get("config_errors", 1)) == 0
            and int(state.get("analyze_issues", 1)) == 0
            and int(state.get("static_guard_violations", 1)) == 0,
            "detail": f"config={state.get('config_errors')}, analyze={state.get('analyze_issues')}, guards={state.get('static_guard_violations')}",
        },
        {
            "id": "3_tests_and_bug_hunter",
            "passed": bool(state.get("offline_tests_passed")) and int(state.get("open_s1_s2_bugs", 1)) == 0,
            "detail": f"tests_ok={state.get('offline_tests_passed')}, open_s1_s2={state.get('open_s1_s2_bugs')}",
        },
        {
            "id": "4_ux_matrix_and_a11y",
            "passed": float(state.get("ux_score_pct", 0.0)) >= float(state.get("min_ux_score_pct", 95.0))
            and int(state.get("ux_s4_count", 1)) == 0
            and int(state.get("ux_s3_count", 1)) == 0,
            "detail": f"ux={state.get('ux_score_pct')}%, S4={state.get('ux_s4_count')}, S3={state.get('ux_s3_count')}",
        },
        {
            "id": "5_external_analyst_anti_clone",
            "passed": float(state.get("external_analyst_score", 0.0)) >= 80.0 and not bool(state.get("clone_risk_flagged", True)),
            "detail": f"analyst={state.get('external_analyst_score')}/100, clone_risk={state.get('clone_risk_flagged')}",
        },
        {
            "id": "6_compliance_and_security",
            "passed": bool(state.get("active_packs_verified")) and bool(state.get("deps_and_size_passed")),
            "detail": f"packs_ok={state.get('active_packs_verified')}, deps_size_ok={state.get('deps_and_size_passed')}",
        },
        {
            "id": "7_release_readiness",
            "passed": float(state.get("solvable_readiness_pct", 0.0)) >= 95.0 and int(state.get("open_solvable_p0", 1)) == 0,
            "detail": f"readiness={state.get('solvable_readiness_pct')}%, open_p0={state.get('open_solvable_p0')}",
        },
        {
            "id": "8_store_submission_pack",
            "passed": bool(state.get("l10n_complete")) and bool(state.get("handoff_generated")) and bool(state.get("legal_pages_ready")),
            "detail": f"l10n={state.get('l10n_complete')}, handoff={state.get('handoff_generated')}, legal={state.get('legal_pages_ready')}",
        },
    ]

    passed_count = sum(1 for g in gates if g["passed"])
    all_passed = passed_count == len(gates)
    return {
        "verdict": "READY_FOR_HUMAN_HANDOFF" if all_passed else "CONTINUE",
        "exit_code": 0 if all_passed else 1,
        "gates_passed": passed_count,
        "gates_total": len(gates),
        "gates": gates,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Evaluate 8-gate App Factory Autopilot convergence.")
    parser.add_argument("--state", required=True, help="Path to pipeline_state.json")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    state = json.loads(Path(args.state).read_text(encoding="utf-8"))
    res = evaluate_pipeline(state)
    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"[pipeline_gate] {res['verdict']} ({res['gates_passed']}/{res['gates_total']} gates passed)")
        for g in res["gates"]:
            mark = "PASS" if g["passed"] else "FAIL"
            print(f"  - [{mark}] {g['id']}: {g['detail']}")
    return res["exit_code"]


if __name__ == "__main__":
    sys.exit(main())
