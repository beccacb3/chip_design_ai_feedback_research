"""Control flow loop: orchestrates the E1-E4 iteration loop and the Section 4.1 final evaluation stage.

Entry point for `make run`:
    python3 -m framework.control_loop configs/experiments/r1_single_file/e1_monolithic.yaml

Entry point for resuming an interrupted run (opt-in `--auto-archive` archives incomplete trials):
    python3 -m framework.control_loop --resume configs/experiments/r1_single_file/e1_monolithic.yaml runs/<exp>/<ts>_<sha> [--auto-archive]

Entry point for `make eval` (re-runs only the final evaluation stage on a saved run):
    python3 -m framework.control_loop --eval-only runs/<experiment>/<timestamp>_<git_sha>
"""

from dataclasses import asdict
from datetime import datetime, timezone
import json
from pathlib import Path
import shutil
import subprocess
import sys
import time
from typing import Callable

import yaml

from designs.standardize import load_design
from framework.config import REPO_ROOT, load_experiment
from framework.feedback import (
    build_generate_prompt,
    build_repair_prompts,
    build_requirement_generate_prompt,
    combine_requirement_testbenches,
    ensure_requirements,
    format_feedback,
    format_requirement_feedback,
    is_requirement_passing,
)
from framework.llm import call_llm, extract_code_block
from framework.models import (
    CheckResult,
    Design,
    DesignRun,
    EvalResult,
    ExperimentConfig,
    FinalEvalConfig,
    Iteration,
    LLMCall,
    Provenance,
    SimulationConfig,
)
from framework.testing import run_final_evaluations, run_iteration_checks


def _cmd_output(cmd: list[str], default: str = "unknown") -> str:
    try:
        res = subprocess.run(cmd, cwd=REPO_ROOT, capture_output=True, text=True, timeout=5)
        return res.stdout.strip().splitlines()[0] if res.returncode == 0 and res.stdout.strip() else default
    except Exception:
        return default


def collect_provenance(timestamp: str) -> Provenance:
    """Record git commit, dirty state, and simulator version for the run folder."""
    sha = _cmd_output(["git", "rev-parse", "--short", "HEAD"])
    dirty_out = _cmd_output(["git", "status", "--porcelain", "-uno"], default="")
    iverilog_ver = _cmd_output(["iverilog", "-V"], default="iverilog not found")
    return Provenance(
        timestamp=timestamp,
        git_commit=sha,
        git_dirty=bool(dirty_out),
        docker_image="spec-fidelity",
        iverilog_version=iverilog_ver,
    )



def _call_with_truncation_retry(llm_fn, model, messages, *, seed):
    """Retry a length-truncated response once.

    Each request passes through the original API safeguards.
    Other exceptions propagate without retry.
    """
    for attempt in range(2):
        try:
            return llm_fn(model, list(messages), seed=seed)
        except RuntimeError as exc:
            if (
                str(exc) != "Incomplete model response: length"
                or attempt == 1
            ):
                raise

            print(
                "[API] Truncated response; retrying once "
                "with identical request settings.",
                flush=True,
            )


_TRUNCATION_CONCISE_NUDGE = (
    "\n\nIMPORTANT: Your previous response hit the token limit and was truncated. "
    "Write a concise, compact SystemVerilog testbench (target under 250 lines) "
    "using loops or tasks instead of repetitive inline code or verbose comments."
)


def _call_per_req_with_truncation_guard(
    llm_fn: Callable,
    model,
    messages: list[dict[str, str]],
    *,
    seed: int,
    req_id: str,
) -> LLMCall | None:
    """Call LLM via standard truncation retry; on repeated length truncation,
    attempt one conciseness-nudged retry, returning None if still truncated.
    """
    try:
        return _call_with_truncation_retry(llm_fn, model, list(messages), seed=seed)
    except RuntimeError as exc:
        if str(exc) != "Incomplete model response: length":
            raise

    print(
        f"[API] Repeated length truncation on [{req_id}]; retrying once with conciseness constraint.",
        flush=True,
    )
    nudged = [dict(m) for m in messages]
    if nudged:
        nudged[-1]["content"] = nudged[-1]["content"] + _TRUNCATION_CONCISE_NUDGE
    try:
        return llm_fn(model, nudged, seed=seed)
    except RuntimeError as exc:
        if str(exc) != "Incomplete model response: length":
            raise
        print(
            f"[WARN] Requirement [{req_id}] still truncated after conciseness retry; marking attempt failed.",
            flush=True,
        )
        return None


def _call_repair(
    config: ExperimentConfig,
    current_tb_code: str,
    feedback_text: str,
    history: list[dict[str, str]],
    seed: int,
    llm_fn: Callable,
) -> tuple[str, list[LLMCall], list[dict[str, str]]]:
    """Execute one repair step (optional root_cause call + fix call) and return updated code."""
    rc_prompt, fix_prompt = build_repair_prompts(
        current_tb_code, feedback_text, config.feedback
    )
    # Preserve the original specification and generation instructions,
    # but do not resend previous testbench versions and repair responses.
    active_msgs = [
        dict(history[0])
    ] if history else []
    calls: list[LLMCall] = []

    if rc_prompt:
        active_msgs.append({"role": "user", "content": rc_prompt})
        rc_call = _call_with_truncation_retry(llm_fn, config.model, list(active_msgs), seed=seed)
        calls.append(rc_call)
        active_msgs.append({"role": "assistant", "content": rc_call.response})

    active_msgs.append({"role": "user", "content": fix_prompt})
    fix_call = _call_with_truncation_retry(llm_fn, config.model, list(active_msgs), seed=seed)
    calls.append(fix_call)
    active_msgs.append({"role": "assistant", "content": fix_call.response})

    # Historical calls are recorded separately in iteration artifacts.
    # Keep only the original generation prompt for future repairs.
    new_history = history[:1]
    return extract_code_block(fix_call.response), calls, new_history


def _req_file_valid(checks: list[CheckResult]) -> bool:
    by_name = {c.name: c for c in checks}
    return bool(
        by_name.get("compile", CheckResult("compile", True, "")).passed
        and by_name.get("simulate", CheckResult("simulate", True, "")).passed
    )


def _req_file_passed(checks: list[CheckResult], req_id: str) -> bool:
    return _req_file_valid(checks) and is_requirement_passing(checks, req_id)


def _select_combinable_tbs(
    req_tbs: dict[str, str],
    req_checks: dict[str, list[CheckResult]],
) -> dict[str, str]:
    """Prefer valid (compiling & golden-passing) requirement files; then compiling files; else all."""
    valid = {rid: code for rid, code in req_tbs.items() if _req_file_valid(req_checks.get(rid, []))}
    if valid:
        return valid
    compiling = {
        rid: code
        for rid, code in req_tbs.items()
        if any(c.name == "compile" and c.passed for c in req_checks.get(rid, []))
    }
    return compiling if compiling else dict(req_tbs)


def _run_design_per_requirement_files(
    config: ExperimentConfig,
    design: Design,
    seed: int,
    design_run_dir: Path,
    iters_root: Path,
    decomp_call: LLMCall | None,
    llm_fn: Callable = call_llm,
) -> tuple[DesignRun, EvalResult]:
    """Opt-in decomposed mode (`feedback.per_requirement_files: true`).

    Generates one standalone testbench file per requirement group, iterates only on
    failing requirement files (freezing passing files untouched), and deterministically
    combines them into a single `testbench.sv` for final evaluation.
    """
    iterations: list[Iteration] = []
    req_tbs: dict[str, str] = {}
    req_histories: dict[str, list[dict[str, str]]] = {}
    req_checks: dict[str, list[CheckResult]] = {}
    req_passed: dict[str, bool] = {}

    max_repairs = max(4, len(design.requirements) * max(1, config.max_iterations - 1))
    repairs_used = 0

    for idx in range(config.max_iterations):
        if idx > 0 and repairs_used >= max_repairs:
            break
        iter_dir = iters_root / f"iter_{idx}"
        req_tbs_dir = iter_dir / "req_tbs"
        req_tbs_dir.mkdir(parents=True, exist_ok=True)
        llm_calls: list[LLMCall] = []
        if idx == 0 and decomp_call is not None:
            llm_calls.append(decomp_call)

        sim_elapsed_total = 0.0

        if idx == 0:
            for req in design.requirements:
                gen_prompt = build_requirement_generate_prompt(design, req, config.feedback)
                hist = [{"role": "user", "content": gen_prompt}]
                call_rec = _call_per_req_with_truncation_guard(
                    llm_fn, config.model, list(hist), seed=seed, req_id=req.id
                )
                req_tb_path = req_tbs_dir / f"tb_{req.id}.sv"
                req_work = iter_dir / req.id
                if call_rec is None:
                    tb_code = f"// LLM response truncated (finish_reason: length) for [{req.id}]\n"
                    req_tbs[req.id] = tb_code
                    req_histories[req.id] = hist
                    req_tb_path.write_text(tb_code)
                    req_work.mkdir(parents=True, exist_ok=True)
                    req_checks[req.id] = [
                        CheckResult(
                            "compile",
                            False,
                            f"Generation for [{req.id}] truncated (finish_reason: length).",
                        )
                    ]
                    req_passed[req.id] = False
                    continue

                llm_calls.append(call_rec)
                hist.append({"role": "assistant", "content": call_rec.response})

                tb_code = extract_code_block(call_rec.response)
                req_tbs[req.id] = tb_code
                req_histories[req.id] = hist

                req_tb_path.write_text(tb_code)

                sim_start = time.monotonic()
                checks_r = run_iteration_checks(
                    design, req_tb_path, req_work, config.simulation, config.testing
                )
                sim_elapsed_total += round(time.monotonic() - sim_start, 4)
                req_checks[req.id] = checks_r
                req_passed[req.id] = _req_file_passed(checks_r, req.id)
        else:
            # Copy current per-requirement files forward; iterate ONLY on failing ones.
            for req in design.requirements:
                req_tb_path = req_tbs_dir / f"tb_{req.id}.sv"
                if req_passed.get(req.id, False):
                    req_tb_path.write_text(req_tbs[req.id])
                    continue
                if repairs_used >= max_repairs:
                    req_tb_path.write_text(req_tbs[req.id])
                    continue

                req_work = iter_dir / req.id
                prev_r_checks = req_checks.get(req.id, [])
                if not _req_file_valid(prev_r_checks):
                    by_name = {c.name: c for c in prev_r_checks}
                    failed = [
                        by_name[n]
                        for n in ("compile", "simulate")
                        if n in by_name and not by_name[n].passed
                    ]
                    validity_fb = format_feedback(failed, config.feedback, iter_dir=req_work)
                    req_context = (
                        f"### Requirement Group `[{req.id}]`\n"
                        f"Requirement: {req.description}\n\n"
                    )
                    req_fb = req_context + validity_fb
                    (req_work / "feedback.md").write_text(req_fb + "\n")
                else:
                    req_fb = format_requirement_feedback(
                        prev_r_checks, req, config.feedback, req_dir=req_work
                    )

                try:
                    new_code, new_calls, new_hist = _call_repair(
                        config, req_tbs[req.id], req_fb, req_histories[req.id], seed, llm_fn
                    )
                except RuntimeError as exc:
                    if str(exc) != "Incomplete model response: length":
                        raise
                    print(
                        f"[API] Repeated length truncation repairing [{req.id}]; "
                        "retrying once with conciseness constraint.",
                        flush=True,
                    )
                    try:
                        new_code, new_calls, new_hist = _call_repair(
                            config,
                            req_tbs[req.id],
                            req_fb + _TRUNCATION_CONCISE_NUDGE,
                            req_histories[req.id],
                            seed,
                            llm_fn,
                        )
                    except RuntimeError as exc2:
                        if str(exc2) != "Incomplete model response: length":
                            raise
                        print(
                            f"[WARN] Repair for [{req.id}] still truncated; "
                            "keeping previous file and continuing.",
                            flush=True,
                        )
                        repairs_used += 1
                        req_tb_path.write_text(req_tbs[req.id])
                        continue
                llm_calls.extend(new_calls)
                repairs_used += 1

                req_tb_path.write_text(new_code)
                sim_start = time.monotonic()
                checks_r = run_iteration_checks(
                    design, req_tb_path, req_work, config.simulation, config.testing
                )
                sim_elapsed_total += round(time.monotonic() - sim_start, 4)

                # Guard against compile/golden regression on an already-valid file.
                if _req_file_valid(prev_r_checks) and not _req_file_valid(checks_r):
                    req_tb_path.write_text(req_tbs[req.id])
                else:
                    req_tbs[req.id] = new_code
                    req_histories[req.id] = new_hist
                    req_checks[req.id] = checks_r
                    req_passed[req.id] = _req_file_passed(checks_r, req.id)

        # Deterministically combine per-requirement files into one unified testbench.sv.
        combinable = _select_combinable_tbs(req_tbs, req_checks)
        combined_code = combine_requirement_testbenches(design, combinable)
        tb_path = iter_dir / "testbench.sv"
        tb_path.write_text(combined_code)

        sim_start = time.monotonic()
        checks = run_iteration_checks(
            design, tb_path, iter_dir, config.simulation, config.testing
        )
        sim_elapsed_total += round(time.monotonic() - sim_start, 4)

        (iter_dir / "llm_calls.json").write_text(
            json.dumps([asdict(c) for c in llm_calls], indent=2) + "\n"
        )
        all_passed = all(c.passed for c in checks) and all(req_passed.values())

        iterations.append(
            Iteration(
                index=idx,
                testbench_path=f"iterations/iter_{idx}/testbench.sv",
                llm_calls=llm_calls,
                checks=checks,
                passed=all_passed,
                sim_wall_time_s=round(sim_elapsed_total, 4),
            )
        )
        if all_passed:
            break

    final_dir = design_run_dir / "final"
    final_dir.mkdir(parents=True, exist_ok=True)
    last_tb = design_run_dir / iterations[-1].testbench_path
    shutil.copy2(last_tb, final_dir / "testbench.sv")

    all_calls = [c for it in iterations for c in it.llm_calls]
    design_run = DesignRun(
        design=design.name,
        seed=seed,
        iterations=iterations,
        final_testbench="final/testbench.sv",
        final_passed=iterations[-1].passed,
        total_tokens=sum(c.prompt_tokens + c.completion_tokens for c in all_calls),
        num_llm_calls=len(all_calls),
        total_cost_usd=round(sum(c.cost_usd for c in all_calls), 6),
        llm_wall_time_s=round(sum(c.wall_time_s for c in all_calls), 4),
        sim_wall_time_s=round(sum(it.sim_wall_time_s for it in iterations), 4),
    )
    (design_run_dir / "run.json").write_text(
        json.dumps(asdict(design_run), indent=2) + "\n"
    )

    eval_result = run_final_evaluations(
        design, design_run, design_run_dir, config.simulation, config.final_eval
    )
    return design_run, eval_result


def run_design(
    config: ExperimentConfig,
    design: Design,
    seed: int,
    design_run_dir: Path,
    llm_fn: Callable = call_llm,
) -> tuple[DesignRun, EvalResult]:
    """Run the generate -> test -> feedback -> fix loop and final evaluation for one design & seed."""
    design_run_dir = Path(design_run_dir)
    iters_root = design_run_dir / "iterations"
    iters_root.mkdir(parents=True, exist_ok=True)

    # Always ensure requirements are decomposed and saved in the run directory (keeping designs/ read-only)
    run_req_file = design_run_dir / "requirements.yaml"
    decomp_call = ensure_requirements(design, config.model, out_path=run_req_file, llm_fn=llm_fn)

    if (
        config.feedback.per_requirement_files
        and config.feedback.decompose_requirements
        and design.requirements
    ):
        return _run_design_per_requirement_files(
            config, design, seed, design_run_dir, iters_root, decomp_call, llm_fn=llm_fn
        )

    iterations: list[Iteration] = []
    history: list[dict[str, str]] = []
    current_tb_code = ""
    max_repairs = 4
    repairs_used = 0

    for idx in range(config.max_iterations):
        if idx > 0 and repairs_used >= max_repairs:
            break
        iter_dir = iters_root / f"iter_{idx}"
        iter_dir.mkdir(parents=True, exist_ok=True)
        llm_calls: list[LLMCall] = []
        if idx == 0 and decomp_call is not None:
            llm_calls.append(decomp_call)

        sim_elapsed_total = 0.0

        if idx == 0:
            gen_prompt = build_generate_prompt(design, config.feedback)
            history.append({"role": "user", "content": gen_prompt})
            call_rec = _call_with_truncation_retry(llm_fn, config.model, list(history), seed=seed)
            llm_calls.append(call_rec)
            history.append({"role": "assistant", "content": call_rec.response})
            current_tb_code = extract_code_block(call_rec.response)

            tb_path = iter_dir / "testbench.sv"
            tb_path.write_text(current_tb_code)

            sim_start = time.monotonic()
            checks = run_iteration_checks(
                design, tb_path, iter_dir, config.simulation, config.testing
            )
            sim_elapsed_total += round(time.monotonic() - sim_start, 4)

        elif not config.feedback.decompose_requirements:
            # E1 (Monolithic): one repair pass for the whole specification per iteration
            prev_iter = iterations[-1]
            prev_dir = iters_root / f"iter_{idx - 1}"
            feedback_text = format_feedback(prev_iter.checks, config.feedback, iter_dir=prev_dir)
            current_tb_code, new_calls, history = _call_repair(
                config, current_tb_code, feedback_text, history, seed, llm_fn
            )
            llm_calls.extend(new_calls)
            repairs_used += 1

            tb_path = iter_dir / "testbench.sv"
            tb_path.write_text(current_tb_code)

            sim_start = time.monotonic()
            checks = run_iteration_checks(
                design, tb_path, iter_dir, config.simulation, config.testing
            )
            sim_elapsed_total += round(time.monotonic() - sim_start, 4)

        else:
            # E2-E4 (Decomposed): loop over each requirement group within the iteration
            prev_checks = iterations[-1].checks
            by_name = {c.name: c for c in prev_checks}
            tb_path = iter_dir / "testbench.sv"

            # If the previous iteration failed to compile, repair compilation first
            # Resolve basic testbench validity before coverage repairs.
            while repairs_used < max_repairs:
                by_name = {c.name: c for c in prev_checks}
                failed = next(
                    (
                        by_name[name]
                        for name in ("compile", "simulate")
                        if name in by_name and not by_name[name].passed
                    ),
                    None,
                )

                if failed is None:
                    break

                repair_dir = iter_dir / f"validity_fix_{repairs_used}"
                repair_dir.mkdir(parents=True, exist_ok=True)

                feedback_text = format_feedback(
                    [failed],
                    config.feedback,
                    iter_dir=repair_dir,
                )

                current_tb_code, new_calls, history = _call_repair(
                    config,
                    current_tb_code,
                    feedback_text,
                    history,
                    seed,
                    llm_fn,
                )
                llm_calls.extend(new_calls)
                repairs_used += 1

                tb_path.write_text(current_tb_code)
                (repair_dir / "testbench.sv").write_text(current_tb_code)

                sim_start = time.monotonic()
                prev_checks = run_iteration_checks(
                    design,
                    tb_path,
                    repair_dir,
                    config.simulation,
                    config.testing,
                )
                sim_elapsed_total += round(
                    time.monotonic() - sim_start, 4
                )

            checks = prev_checks
            for req in design.requirements:
                validity = {c.name: c.passed for c in checks}
                if not (
                    validity.get("compile", False)
                    and validity.get("simulate", False)
                ):
                    break
                if repairs_used >= max_repairs:
                    break
                if is_requirement_passing(checks, req.id):
                    continue

                req_dir = iter_dir / req.id
                req_fb = format_requirement_feedback(
                    checks, req, config.feedback, req_dir=req_dir
                )
                current_tb_code, new_calls, history = _call_repair(
                    config, current_tb_code, req_fb, history, seed, llm_fn
                )
                llm_calls.extend(new_calls)
                repairs_used += 1

                (req_dir / "testbench.sv").write_text(current_tb_code)
                tb_path.write_text(current_tb_code)

                sim_start = time.monotonic()
                checks = run_iteration_checks(
                    design, tb_path, iter_dir, config.simulation, config.testing
                )
                sim_elapsed_total += round(time.monotonic() - sim_start, 4)
                if all(c.passed for c in checks):
                    break

        # Fallback when no localized repair was performed.
        if not tb_path.exists():
            if repairs_used < max_repairs and not all(c.passed for c in checks):
                feedback_text = format_feedback(
                    checks, config.feedback, iter_dir=iter_dir
                )
                current_tb_code, new_calls, history = _call_repair(
                    config, current_tb_code, feedback_text,
                    history, seed, llm_fn
                )
                llm_calls.extend(new_calls)
                repairs_used += 1
                tb_path.write_text(current_tb_code)

                sim_start = time.monotonic()
                checks = run_iteration_checks(
                    design, tb_path, iter_dir,
                    config.simulation, config.testing
                )
                sim_elapsed_total += round(
                    time.monotonic() - sim_start, 4
                )
            else:
                tb_path.write_text(current_tb_code)

        (iter_dir / "llm_calls.json").write_text(
            json.dumps([asdict(c) for c in llm_calls], indent=2) + "\n"
        )
        all_passed = all(c.passed for c in checks)

        iterations.append(
            Iteration(
                index=idx,
                testbench_path=f"iterations/iter_{idx}/testbench.sv",
                llm_calls=llm_calls,
                checks=checks,
                passed=all_passed,
                sim_wall_time_s=round(sim_elapsed_total, 4),
            )
        )
        if all_passed:
            break

    if repairs_used >= max_repairs and not iterations[-1].passed:
        print(
            f"  [STOP] Repair budget exhausted "
            f"({repairs_used}/{max_repairs})",
            flush=True,
        )

    # Copy the winning (or last) iteration's testbench to final/testbench.sv
    final_dir = design_run_dir / "final"
    final_dir.mkdir(parents=True, exist_ok=True)
    last_tb = design_run_dir / iterations[-1].testbench_path
    shutil.copy2(last_tb, final_dir / "testbench.sv")

    all_calls = [c for it in iterations for c in it.llm_calls]
    design_run = DesignRun(
        design=design.name,
        seed=seed,
        iterations=iterations,
        final_testbench="final/testbench.sv",
        final_passed=iterations[-1].passed,
        total_tokens=sum(c.prompt_tokens + c.completion_tokens for c in all_calls),
        num_llm_calls=len(all_calls),
        total_cost_usd=round(sum(c.cost_usd for c in all_calls), 6),
        llm_wall_time_s=round(sum(c.wall_time_s for c in all_calls), 4),
        sim_wall_time_s=round(sum(it.sim_wall_time_s for it in iterations), 4),
    )
    (design_run_dir / "run.json").write_text(
        json.dumps(asdict(design_run), indent=2) + "\n"
    )

    # Final stage: compose and run Section 4.1 evaluations (`config.final_eval.metrics`)
    eval_result = run_final_evaluations(
        design, design_run, design_run_dir, config.simulation, config.final_eval
    )
    return design_run, eval_result


def write_summary(run_root: Path, experiment_name: str, model_id: str, evals: list[EvalResult]) -> dict:
    """Aggregate all EvalResults in a run folder into summary.json."""
    n = len(evals) or 1
    mutation_scores = [e.mutation_score for e in evals if e.mutation_score is not None]

    def valid_scores(field):
        return [
            getattr(e, field) for e in evals
            if getattr(e, field) is not None
        ]

    def average(values):
        return round(sum(values) / len(values), 4) if values else None

    code_scores = valid_scores("code_coverage_score")
    req_scores = valid_scores("req_group_coverage_score")
    func_scores = valid_scores("functional_coverage_score")
    fp_scores = valid_scores("false_positive")

    reference_evals = [e for e in evals if e.golden_tb_comparison_available]
    summary = {
        "experiment": experiment_name,
        "model": model_id,
        "run_folder": str(run_root.relative_to(REPO_ROOT)) if run_root.is_relative_to(REPO_ROOT) else str(run_root),
        "num_trials": len(evals),
        # 4.1.3 Golden RTL Acceptance
        "compile_pass_rate": round(sum(e.compiles for e in evals) / n, 4),
        "golden_rtl_acceptance_rate": round(sum(e.golden_rtl_passed for e in evals) / n, 4),
        "false_positive_rate": average(fp_scores),
        "false_positive_trials": len(fp_scores),
        # 4.1.2 Mutation Testing
        "avg_mutation_score": round(sum(mutation_scores) / len(mutation_scores), 4) if mutation_scores else None,
        "mutation_trials": len(mutation_scores),
        # 4.1.5 Code Coverage
        "avg_code_coverage": average(code_scores),
        "code_coverage_trials": len(code_scores),
        # 4.1.6 Requirement Group Coverage
        "avg_req_group_coverage": average(req_scores),
        "req_group_coverage_trials": len(req_scores),
        # 4.1.7 Functional Coverage
        "avg_functional_coverage": average(func_scores),
        "functional_coverage_trials": len(func_scores),
        # 4.1.1 FixMe Golden TB Comparison
        "avg_missed_scenarios_vs_golden": round(sum(len(e.missed_scenarios_vs_golden) for e in reference_evals) / len(reference_evals), 2) if reference_evals else None,
        "reference_comparison_trials": len(reference_evals),
        # 4.1.4 Computational Cost
        "avg_turns": round(sum(e.turns for e in evals) / n, 2),
        "total_llm_calls": sum(e.num_llm_calls for e in evals),
        "total_tokens": sum(e.total_tokens for e in evals),
        "total_cost_usd": round(sum(e.total_cost_usd for e in evals), 6),
        "total_llm_wall_time_s": round(sum(e.llm_wall_time_s for e in evals), 2),
        "total_sim_wall_time_s": round(sum(e.sim_wall_time_s for e in evals), 2),
        "per_trial": [asdict(e) for e in evals],
    }
    (run_root / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    return summary


def _run_group_from_config_path(config_path: str) -> Path | None:
    """Return the subfolder relative to configs/experiments/ if config_path lives under one."""
    p = Path(config_path)
    resolved = p.resolve() if p.is_absolute() else (REPO_ROOT / p).resolve()
    exp_root = (REPO_ROOT / "configs" / "experiments").resolve()
    try:
        rel_parent = resolved.relative_to(exp_root).parent
    except ValueError:
        return None
    if rel_parent == Path(".") or "profiles" in rel_parent.parts:
        return None
    return rel_parent


def run_experiment(
    config_path: str,
    llm_fn: Callable = call_llm,
    resume: Path | None = None,
    auto_archive: bool = False,
) -> Path:
    """Load config, create runs/[<group>/]<experiment>/<timestamp>_<git_sha>/, and run all designs."""
    config = load_experiment(config_path)
    now = datetime.now(timezone.utc)
    ts = now.strftime("%Y-%m-%d_%H%M%S")
    prov = collect_provenance(now.isoformat())

    if resume:
        run_root = Path(resume).resolve()
    else:
        group = _run_group_from_config_path(config_path)
        base_runs = (REPO_ROOT / "runs" / group) if group else (REPO_ROOT / "runs")
        run_root = base_runs / config.name / f"{ts}_{prov.git_commit}"
    if resume:
        if not run_root.is_dir():
            raise ValueError("Resume directory does not exist")
        if yaml.safe_load((run_root / "config.yaml").read_text()) != asdict(config):
            raise ValueError("Resume configuration differs from saved configuration")
        saved = json.loads((run_root / "provenance.json").read_text())
        if saved["git_commit"] != prov.git_commit or saved["git_dirty"] or prov.git_dirty:
            raise ValueError("Resume requires the same clean git commit")
    else:
        run_root.mkdir(parents=True, exist_ok=False)
        (run_root / "config.yaml").write_text(yaml.safe_dump(asdict(config), sort_keys=False))
        (run_root / "provenance.json").write_text(json.dumps(asdict(prov), indent=2) + "\n")

    evals: list[EvalResult] = []
    for d_rel in config.designs.paths:
        design = load_design(REPO_ROOT / d_rel)
        for seed in config.seeds:
            trial_dir = run_root / f"{design.name}__seed{seed}"
            print(f"[{config.name}] running {design.name} (seed={seed})...")
            checkpoint = trial_dir / "completed_eval.json"
            if resume and checkpoint.is_file():
                raw = json.loads(checkpoint.read_text())
                raw["checks"] = [CheckResult(**c) for c in raw.get("checks", [])]
                eval_res = EvalResult(**raw)
                print("  -> reusing completed trial")
            else:
                if trial_dir.exists():
                    if auto_archive:
                        archive_name = f"{trial_dir.name}__incomplete_{datetime.now(timezone.utc).strftime('%Y%m%d_%H%M%S')}"
                        archive_dir = trial_dir.parent / archive_name
                        print(f"  -> incomplete trial at {trial_dir.name}; archiving to {archive_name} and re-running")
                        trial_dir.rename(archive_dir)
                    else:
                        raise RuntimeError(f"Incomplete trial at {trial_dir}; archive it outside the run folder before resuming. Its API costs remain spent.")
                _, eval_res = run_design(config, design, seed, trial_dir, llm_fn=llm_fn)
                tmp = checkpoint.with_suffix(".tmp")
                tmp.write_text(json.dumps(asdict(eval_res), indent=2) + "\n")
                tmp.replace(checkpoint)
            evals.append(eval_res)
            write_summary(run_root, config.name, config.model.model_id, evals)
            print(
                f"  -> golden_accept={eval_res.golden_rtl_passed}, "
                f"mutation_score={format(eval_res.mutation_score, '.0%') if eval_res.mutation_score is not None else 'N/A'}, "
                f"code_cov={format(eval_res.code_coverage_score, '.0%') if eval_res.code_coverage_score is not None else 'N/A'}, "
                f"req_cov={format(eval_res.req_group_coverage_score, '.0%') if eval_res.req_group_coverage_score is not None else 'N/A'}, "
                f"func_cov={format(eval_res.functional_coverage_score, '.0%') if eval_res.functional_coverage_score is not None else 'N/A'}, "
                f"turns={eval_res.turns}"
            )

    write_summary(run_root, config.name, config.model.model_id, evals)
    rel_root = run_root.relative_to(REPO_ROOT) if run_root.is_relative_to(REPO_ROOT) else run_root
    print(f"[{config.name}] finished -> {rel_root}")
    return run_root


def reevaluate_run(run_root: Path) -> dict:
    """Re-run only the final evaluation stage on an existing run folder."""
    run_root = Path(run_root).resolve()
    cfg_dict = yaml.safe_load((run_root / "config.yaml").read_text())
    sim = SimulationConfig(**cfg_dict["simulation"])
    final_cfg = FinalEvalConfig(**cfg_dict["final_eval"])
    design_map = {
        load_design(REPO_ROOT / p).name: load_design(REPO_ROOT / p)
        for p in cfg_dict["designs"]["paths"]
    }

    evals: list[EvalResult] = []
    for run_json in sorted(run_root.glob("*__seed*/run.json")):
        trial_dir = run_json.parent
        if "__incomplete_" in trial_dir.name:
            continue
        raw_run = json.loads(run_json.read_text())
        iters = [
            Iteration(
                index=it["index"],
                testbench_path=it["testbench_path"],
                llm_calls=[LLMCall(**c) for c in it["llm_calls"]],
                checks=[CheckResult(**ch) for ch in it["checks"]],
                passed=it["passed"],
                sim_wall_time_s=float(it.get("sim_wall_time_s", 0.0)),
            )
            for it in raw_run["iterations"]
        ]
        design_run = DesignRun(
            design=raw_run["design"],
            seed=raw_run["seed"],
            iterations=iters,
            final_testbench=raw_run["final_testbench"],
            final_passed=raw_run["final_passed"],
            total_tokens=raw_run["total_tokens"],
            num_llm_calls=int(raw_run.get("num_llm_calls", sum(len(it.llm_calls) for it in iters))),
            total_cost_usd=raw_run["total_cost_usd"],
            llm_wall_time_s=float(raw_run.get("llm_wall_time_s", raw_run.get("total_wall_time_s", 0.0))),
            sim_wall_time_s=float(raw_run.get("sim_wall_time_s", 0.0)),
        )
        evals.append(
            run_final_evaluations(
                design_map[design_run.design], design_run, trial_dir, sim, final_cfg
            )
        )

    return write_summary(run_root, cfg_dict["name"], cfg_dict["model"]["model_id"], evals)


def main():
    args = sys.argv[1:]
    if len(args) == 2 and args[0] == "--eval-only":
        reevaluate_run(Path(args[1]))
        return 0
    if args and args[0] == "--resume":
        auto_archive = "--auto-archive" in args
        pos = [a for a in args[1:] if a != "--auto-archive"]
        if len(pos) == 2:
            run_experiment(pos[0], resume=Path(pos[1]), auto_archive=auto_archive)
            return 0
    if len(args) == 1:
        run_experiment(args[0])
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
