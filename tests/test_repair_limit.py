from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from framework.config import load_experiment
from framework.control_loop import run_design
from framework.models import LLMCall, CheckResult
from designs.standardize import load_design

experiments = [
    "pilot_e1_monolithic",
    "pilot_e2_requirement_groups",
    "pilot_e3_req_code_coverage",
    "pilot_e4_functional_coverage",
]

for experiment in experiments:
    config = load_experiment(
        f"tests/smoke/configs/experiments/{experiment}.yaml"
    )

    design = load_design(Path("designs/fixme/raminfr"))
    calls = []

    def fake_llm(model, prompt, seed=None):
        calls.append(prompt)

        return LLMCall(
            model=model.model_id,
            prompt=str(prompt),
            response=(
                "```systemverilog\n"
                f"module tb; // call {len(calls)}\n"
                "endmodule\n```"
            ),
            prompt_tokens=100,
            completion_tokens=50,
            cost_usd=0.0,
            wall_time_s=0.0,
        )

    def failing_checks(*args, **kwargs):
        return [
            CheckResult(
                name="compile",
                passed=True,
                summary="Compilation passed",
            ),
            CheckResult(
                name="simulate",
                passed=False,
                summary="Intentional failure",
            ),
        ]

    def requirement_feedback(*args, **kwargs):
        kwargs["req_dir"].mkdir(
            parents=True, exist_ok=True
        )
        return "Intentional requirement failure"

    with TemporaryDirectory() as tmp:
        root = Path(tmp)

        with (
            patch(
                "framework.control_loop.ensure_requirements",
                return_value=None,
            ),
            patch(
                "framework.control_loop.run_iteration_checks",
                side_effect=failing_checks,
            ),
            patch(
                "framework.control_loop.is_requirement_passing",
                return_value=False,
            ),
            patch(
                "framework.control_loop.format_feedback",
                return_value="Intentional simulation failure",
            ),
            patch(
                "framework.control_loop.format_requirement_feedback",
                side_effect=requirement_feedback,
            ),
            patch(
                "framework.control_loop.run_final_evaluations",
                return_value=None,
            ),
        ):
            run, _ = run_design(
                config, design, 0, root,
                llm_fn=fake_llm,
            )

        assert len(calls) == 9, len(calls)
        assert run.num_llm_calls == 9
        assert not run.final_passed
        assert len(run.iterations) <= 5

        final_tb = root / "final/testbench.sv"

        assert final_tb.exists()
        assert "call 9" in final_tb.read_text()

        print(
            f"[PASS] {experiment}: "
            f"{len(calls)} calls, "
            f"{len(run.iterations)} iterations, "
            "latest testbench preserved"
        )

print("ALL REPAIR LIMIT TESTS PASSED")
