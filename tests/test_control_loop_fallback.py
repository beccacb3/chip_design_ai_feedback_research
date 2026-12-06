"""Regression test for unlocalized simulation failures."""

from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
from dataclasses import replace

from designs.standardize import load_design
from framework.config import load_experiment
from framework.control_loop import run_design
from framework.models import CheckResult, LLMCall

design = load_design(
    Path("tests/smoke/designs/counter4")
)

config = replace(
    load_experiment(
        "configs/experiments/r1_single_file/e2_requirement_groups.yaml"
    ),
    max_iterations=2,
)

golden_tb = Path(
    "tests/smoke/designs/counter4/golden/tb/counter4_tb.sv"
).read_text()

calls = []

def fake_llm(model, prompt, seed=None):
    calls.append(prompt)

    response = (
        "The simulation failure requires a global repair."
        if len(calls) == 2
        else f"```systemverilog\n{golden_tb}\n```"
    )

    return LLMCall(
        model=model.model_id,
        prompt=str(prompt),
        response=response,
        prompt_tokens=100,
        completion_tokens=50,
        cost_usd=0.0,
        wall_time_s=0.0,
    )

def checks(passed):
    return [
        CheckResult(
            name="compile",
            passed=True,
            summary="Compilation passed",
        ),
        CheckResult(
            name="simulate",
            passed=passed,
            summary=(
                "Simulation passed"
                if passed
                else "Unlocalized simulation failure"
            ),
        ),
        CheckResult(
            name="requirement_groups",
            passed=True,
            summary="All requirement groups passed",
            details={
                "groups": {
                    req.id: {"passed": True}
                    for req in design.requirements
                }
            },
        ),
    ]

with TemporaryDirectory() as tmp:
    trial = Path(tmp) / "trial"

    with patch(
        "framework.control_loop.run_iteration_checks",
        side_effect=[checks(False), checks(True)],
    ), patch(
        "framework.control_loop.is_requirement_passing",
        return_value=True,
    ):
        result, evaluation = run_design(
            config,
            design,
            seed=0,
            design_run_dir=trial,
            llm_fn=fake_llm,
        )

    assert len(result.iterations) == 2
    assert result.final_passed
    assert len(calls) == 3

    assert (
        trial / "iterations/iter_1/testbench.sv"
    ).exists()

    assert (
        trial / "final/testbench.sv"
    ).exists()

    print("[PASS] Unlocalized simulation failure repaired")
    print("[PASS] Iteration testbench preserved")
    print("[PASS] Final testbench preserved")
    print("[PASS] Expected three mocked LLM calls")

print("ALL FALLBACK TESTS PASSED")
