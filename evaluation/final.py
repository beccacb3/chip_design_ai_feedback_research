"""Final-only evaluation functions (Section 4.1 of the Research Ideation Report).

While `evaluation/testbench.py` defines single-testbench checks (`compile`,
`simulate`, `requirement_groups`, `req_code_coverage`, `req_functional_coverage`,
`mutations`), this module defines the final-only evaluations that compare against
the reference golden testbench or summarize the full refinement trajectory:

  - `eval_golden_tb_comparison` -- §4.1.1 FixMe Golden Testbenches comparison
  - `eval_golden_rtl_acceptance` -- §4.1.3 Golden RTL Acceptance (no false positives)
  - `eval_computational_cost`   -- §4.1.4 Computational Cost (tokens, iterations, API calls, sim time)
"""

from pathlib import Path

from evaluation.testbench import (
    REPO_ROOT,
    check_req_code_coverage,
    check_req_functional_coverage,
)
from framework.models import (
    CheckResult,
    Design,
    DesignRun,
    SimulationConfig,
    TestingConfig,
)


def eval_golden_tb_comparison(
    design: Design,
    design_run: DesignRun,
    design_run_dir: Path,
    sim: SimulationConfig,
    prior_results: dict[str, CheckResult],
) -> CheckResult:
    """Compare valid generated and reference coverage measurements."""

    def score(result, key):
        if result is None:
            return None
        if result.details.get("available") is False:
            return None
        return result.details.get(key)

    gen_cov = prior_results.get("req_code_coverage")
    gen_fcov = prior_results.get("req_functional_coverage")

    gen_cov_score = score(gen_cov, "coverage_score")
    gen_fcov_score = score(gen_fcov, "functional_coverage_score")

    def unavailable(reason):
        return CheckResult(
            name="golden_tb_comparison",
            passed=False,
            summary=f"Reference comparison unavailable: {reason}.",
            details={
                "available": False,
                "reason": reason,
                "golden_code_coverage": None,
                "generated_code_coverage": gen_cov_score,
                "golden_functional_coverage": None,
                "generated_functional_coverage": gen_fcov_score,
                "missed_scenarios_vs_golden": [],
                "extra_scenarios_over_golden": [],
            },
        )

    if not design.golden_tb:
        return unavailable("no_reference_testbench")

    if gen_cov_score is None or gen_fcov_score is None:
        return unavailable("invalid_generated_coverage")

    golden_tb_path = REPO_ROOT / design.golden_tb[0]
    work_dir = Path(design_run_dir) / "final" / "golden_tb_work"

    g_cov = check_req_code_coverage(
        design, golden_tb_path, work_dir, sim,
        TestingConfig(name="req_code_coverage")
    )

    g_fcov = check_req_functional_coverage(
        design, golden_tb_path, work_dir, sim,
        TestingConfig(name="req_functional_coverage")
    )

    g_cov_score = score(g_cov, "coverage_score")
    g_fcov_score = score(g_fcov, "functional_coverage_score")

    if g_cov_score is None or g_fcov_score is None:
        return unavailable("invalid_reference_coverage")

    gen_hit_cps = set(gen_fcov.details.get("hit_coverpoints", []))
    g_hit_cps = set(g_fcov.details.get("hit_coverpoints", []))

    missed = sorted(g_hit_cps - gen_hit_cps)
    extra = sorted(gen_hit_cps - g_hit_cps)

    return CheckResult(
        name="golden_tb_comparison",
        passed=not missed,
        summary=(
            f"Generated code coverage={gen_cov_score:.0%}, "
            f"reference={g_cov_score:.0%}; "
            f"generated functional coverage={gen_fcov_score:.0%}, "
            f"reference={g_fcov_score:.0%}; "
            f"missed scenarios={missed}; extra scenarios={extra}."
        ),
        details={
            "available": True,
            "golden_code_coverage": g_cov_score,
            "generated_code_coverage": gen_cov_score,
            "golden_functional_coverage": g_fcov_score,
            "generated_functional_coverage": gen_fcov_score,
            "missed_scenarios_vs_golden": missed,
            "extra_scenarios_over_golden": extra,
        },
    )


def eval_golden_rtl_acceptance(
    design: Design,
    design_run: DesignRun,
    design_run_dir: Path,
    sim: SimulationConfig,
    prior_results: dict[str, CheckResult],
) -> CheckResult:
    """Distinguish acceptance, false positives, and invalid evaluations."""
    from evaluation.failure_detection import is_functional_failure

    comp = prior_results.get("compile")
    sim_res = prior_results.get("simulate")

    compiled = bool(comp and comp.passed)
    sim_passed = bool(sim_res and sim_res.passed)

    accepted = compiled and sim_passed

    details = sim_res.details if sim_res else {}

    combined = (
        details.get("stdout", "")
        + "\n"
        + details.get("stderr", "")
    )

    false_positive = None

    if accepted:
        status = "accepted"
        false_positive = False
        summary = "Accepted golden RTL."

    elif not compiled:
        status = "compile_failed"
        summary = "Failed to compile against golden RTL."

    elif is_functional_failure(combined):
        status = "false_positive"
        false_positive = True
        summary = "Testbench explicitly rejected golden RTL."

    else:
        status = "inconclusive"
        summary = "Simulation failed without confirmed functional rejection."

    return CheckResult(
        name="golden_rtl_acceptance",
        passed=accepted,
        summary=summary,
        details={
            "accepted": accepted,
            "false_positive": false_positive,
            "status": status,
        },
    )


def eval_computational_cost(
    design: Design,
    design_run: DesignRun,
    design_run_dir: Path,
    sim: SimulationConfig,
    prior_results: dict[str, CheckResult],
) -> CheckResult:
    """§4.1.4: Record LLM tokens, iterations, LLM API calls, cost ($), and simulation execution time."""
    turns = len(design_run.iterations)
    summary = (
        f"Iterations={turns}, LLM calls={design_run.num_llm_calls}, "
        f"tokens={design_run.total_tokens}, cost=${design_run.total_cost_usd:.6f}, "
        f"llm_time={design_run.llm_wall_time_s:.2f}s, sim_time={design_run.sim_wall_time_s:.2f}s."
    )
    return CheckResult(
        name="computational_cost",
        passed=True,
        summary=summary,
        details={
            "turns": turns,
            "num_llm_calls": design_run.num_llm_calls,
            "total_tokens": design_run.total_tokens,
            "total_cost_usd": design_run.total_cost_usd,
            "llm_wall_time_s": design_run.llm_wall_time_s,
            "sim_wall_time_s": design_run.sim_wall_time_s,
        },
    )
