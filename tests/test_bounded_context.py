"""Verify that repair context does not accumulate across calls."""

import json

from framework.config import load_experiment
from framework.control_loop import _call_repair
from framework.models import LLMCall

for experiment in [
    "pilot_e1_monolithic",
    "pilot_e2_requirement_groups",
    "pilot_e3_req_code_coverage",
    "pilot_e4_functional_coverage",
]:
    config = load_experiment(
        f"tests/smoke/configs/experiments/{experiment}.yaml"
    )

    history = [
        {
            "role": "user",
            "content": "ORIGINAL_SPECIFICATION",
        },
        {
            "role": "assistant",
            "content": "OBSOLETE_TESTBENCH",
        },
    ]

    sizes = []

    def fake_llm(model, prompt, seed=None):
        serialized = json.dumps(prompt)
        sizes.append(len(serialized))

        assert "ORIGINAL_SPECIFICATION" in serialized
        assert "OBSOLETE_TESTBENCH" not in serialized

        assert len(prompt) <= 4

        return LLMCall(
            model=model.model_id,
            prompt=serialized,
            response="```systemverilog\nmodule tb; endmodule\n```",
            prompt_tokens=100,
            completion_tokens=50,
            cost_usd=0.0,
            wall_time_s=0.0,
        )

    for i in range(30):
        code, calls, history = _call_repair(
            config,
            "module tb; endmodule",
            "Current simulation failure",
            history,
            seed=0,
            llm_fn=fake_llm,
        )

        assert len(history) == 1

    assert max(sizes) == max(sizes[:2])

    print(
        f"[PASS] {experiment}: "
        f"30 repairs, {len(sizes)} mocked calls, "
        f"maximum context {max(sizes)} characters"
    )

print("ALL BOUNDED CONTEXT TESTS PASSED")
