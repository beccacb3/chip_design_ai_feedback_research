"""Tests for composable black-box mutation feedback (`req_mutation_testing`)
and strict disjointness between `feedback_mutants/` and held-out `golden/mutants/`."""

import hashlib
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory
import unittest

from designs.standardize import check_design, load_design
from evaluation.testbench import check_req_mutation_testing
from framework.config import load_experiment
from framework.control_loop import run_design
from framework.feedback import format_requirement_feedback, is_requirement_passing
from framework.models import LLMCall, SimulationConfig, TestingConfig


# Exercises all counter4 lines & coverpoints (100% code + 100% functional cov),
# passes golden RTL, but omits value checks during increment/hold/wrap so mutants survive.
TB_COUNTER4_WEAK_ASSERTIONS = """`timescale 1ns/1ps
module tb_counter4;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        reset = 0;
        @(posedge clk); #1;
        en = 1;
        repeat (18) @(posedge clk);
        en = 0;
        repeat (2) @(posedge clk);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
"""

# Full self-checking counter4 testbench that kills both feedback and held-out golden mutants.
TB_COUNTER4_STRONG_ASSERTIONS = """`timescale 1ns/1ps
module tb_counter4;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    reg [3:0] exp_q = 4'd0;
    integer i;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        if (q !== 4'd0) $fatal(1, "FAIL: [REQ_RESET] expected 0 got %0d", q);
        reset = 0;
        en = 0;
        @(posedge clk); #1;
        if (q !== 4'd0) $fatal(1, "FAIL: [REQ_HOLD] expected 0 got %0d", q);
        en = 1;
        exp_q = 4'd0;
        for (i = 0; i < 18; i = i + 1) begin
            @(posedge clk); #1;
            exp_q = exp_q + 4'd1;
            if (q !== exp_q) $fatal(1, "FAIL: [REQ_INCREMENT] [REQ_WRAP] expected %0d got %0d", exp_q, q);
        end
        en = 0;
        @(posedge clk); #1;
        if (q !== exp_q) $fatal(1, "FAIL: [REQ_HOLD] expected %0d got %0d", exp_q, q);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
"""


class ComposableMutationFeedbackTests(unittest.TestCase):
    def test_e5_yaml_configs_compose_req_mutation_testing(self):
        for cfg_path in (
            "configs/experiments/exploratory_e5/e5_mutation_feedback.yaml",
            "configs/experiments/exploratory_e5/e5_mutation_feedback_deepseek.yaml",
            "configs/experiments/exploratory_e5/pilot_e5_mutation_feedback_deepseek.yaml",
        ):
            cfg = load_experiment(cfg_path)
            check_names = [t.name for t in cfg.testing]
            self.assertIn("req_mutation_testing", check_names)
            self.assertIn("req_functional_coverage", check_names)
            self.assertIn("mutation_testing", cfg.final_eval.metrics)

    def test_feedback_mutants_are_disjoint_from_golden_mutants(self):
        design = load_design(Path("designs/examples/counter4"))
        self.assertTrue(design.golden_mutants, "counter4 must have held-out golden_mutants")
        self.assertTrue(design.feedback_mutants, "counter4 must have disjoint feedback_mutants")

        golden_hashes = {
            hashlib.sha256(Path(p).read_bytes()).hexdigest()
            for p in design.golden_mutants
        }
        feedback_hashes = {
            hashlib.sha256(Path(p).read_bytes()).hexdigest()
            for p in design.feedback_mutants
        }
        self.assertEqual(golden_hashes & feedback_hashes, set())

    def test_check_design_detects_feedback_golden_mutant_leakage(self):
        src = Path("designs/examples/counter4")
        with TemporaryDirectory() as tmp:
            dst = Path(tmp) / "counter4"
            shutil.copytree(src, dst)
            # Deliberately copy a held-out golden mutant into feedback_mutants/
            golden_m = sorted((dst / "golden" / "mutants").glob("*.*v"))[0]
            fb_dir = dst / "feedback_mutants"
            fb_dir.mkdir(exist_ok=True)
            shutil.copy2(golden_m, fb_dir / "leaked_mutant.v")

            problems = check_design(dst)
            self.assertTrue(
                any("train/eval leakage" in p for p in problems),
                f"Expected leakage detection, got: {problems}",
            )

    def test_req_mutation_testing_black_box_feedback_and_no_leakage(self):
        design = load_design(Path("designs/examples/counter4"))
        sim = SimulationConfig(name="iverilog", tool="iverilog", timeout_s=10, isolate_cwd=True)
        cfg = TestingConfig(name="req_mutation_testing", options={"min_kill_rate": 1.0})

        with TemporaryDirectory() as tmp:
            iter_dir = Path(tmp) / "iter_0"
            iter_dir.mkdir()
            tb = iter_dir / "testbench.sv"
            tb.write_text(TB_COUNTER4_WEAK_ASSERTIONS)

            res = check_req_mutation_testing(design, tb, iter_dir, sim, cfg)
            self.assertFalse(res.passed)
            self.assertTrue(res.details["available"])
            self.assertGreater(res.details["mutants_survived"], 0)
            # Must NEVER leak mutant filenames or held-out golden mutant names into summary
            for p in design.feedback_mutants + design.golden_mutants:
                self.assertNotIn(Path(p).name, res.summary)

            # Verify localized requirement pass/fail & feedback formatting
            affected_reqs = [
                req
                for req in design.requirements
                if res.details["per_requirement_group"][req.id]["mutants_survived"] > 0
            ]
            self.assertTrue(affected_reqs, "At least one requirement group should map to a surviving mutant")
            for req in affected_reqs:
                self.assertFalse(is_requirement_passing([res], req.id))
                fb = format_requirement_feedback([res], req, load_experiment("configs/experiments/exploratory_e5/e5_mutation_feedback.yaml").feedback)
                self.assertIn("Requirement mutation testing", fb)
                for p in design.feedback_mutants + design.golden_mutants:
                    self.assertNotIn(Path(p).name, fb)

            # Strong TB kills all feedback mutants
            tb_strong = iter_dir / "strong.sv"
            tb_strong.write_text(TB_COUNTER4_STRONG_ASSERTIONS)
            res_strong = check_req_mutation_testing(design, tb_strong, Path(tmp) / "iter_1", sim, cfg)
            self.assertTrue(res_strong.passed)
            self.assertEqual(res_strong.details["mutants_survived"], 0)

    def test_e5_control_loop_repairs_weak_assertions_and_kills_held_out_golden_mutants(self):
        design = load_design(Path("designs/examples/counter4"))
        config = load_experiment("configs/experiments/exploratory_e5/e5_mutation_feedback_deepseek.yaml")
        config.max_iterations = 2

        calls = {"count": 0}

        def fake_llm(model, messages, seed=None):
            calls["count"] += 1
            if len(messages) == 1:
                # Iter 0: passes golden + 100% code + 100% func cov, but weak assertions!
                resp = f"```systemverilog\n{TB_COUNTER4_WEAK_ASSERTIONS}\n```"
            elif "Using your explanation above" not in messages[-1]["content"]:
                resp = "Root cause: assertions are missing for counter transitions."
            else:
                resp = f"```systemverilog\n{TB_COUNTER4_STRONG_ASSERTIONS}\n```"
            return LLMCall(
                model=model.model_id,
                prompt=messages[-1]["content"][:120],
                response=resp,
                prompt_tokens=20,
                completion_tokens=20,
                cost_usd=0.0,
                wall_time_s=0.01,
            )

        with TemporaryDirectory() as tmp:
            trial_dir = Path(tmp) / "counter4__seed0"
            design_run, eval_res = run_design(config, design, seed=0, design_run_dir=trial_dir, llm_fn=fake_llm)
            # Iter 0 should fail ONLY req_mutation_testing, triggering iter 1 repair
            self.assertEqual(len(design_run.iterations), 2)
            self.assertFalse(design_run.iterations[0].passed)
            self.assertTrue(design_run.iterations[1].passed)
            # Final eval tests against HELD-OUT golden/mutants/ and kills 100%
            self.assertTrue(eval_res.golden_rtl_passed)
            self.assertEqual(eval_res.mutation_score, 1.0)
            self.assertEqual(eval_res.mutants_killed, eval_res.mutants_total)

    def test_report_exclude_omits_optional_e5_runs(self):
        import json
        from evaluation.report import build_report

        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            for exp in ("e4_functional_coverage_deepseek", "pilot_e5_mutation_feedback_deepseek", "ab_clean3_e5_deepseek"):
                d = root / exp / "2026-12-03_000000_deadbee"
                d.mkdir(parents=True)
                (d / "summary.json").write_text(json.dumps({
                    "experiment": exp,
                    "model": "deepseek/deepseek-v4-flash-0731",
                    "num_trials": 3,
                    "golden_rtl_acceptance_rate": 1.0,
                    "avg_turns": 1.0,
                    "total_llm_calls": 3,
                    "total_tokens": 1000,
                    "total_cost_usd": 0.01,
                    "total_sim_wall_time_s": 0.5,
                }))

            full_table = build_report(root)
            self.assertIn("e4_functional_coverage_deepseek", full_table)
            self.assertIn("pilot_e5_mutation_feedback_deepseek", full_table)
            self.assertIn("ab_clean3_e5_deepseek", full_table)

            e1_e4_only = build_report(root, exclude_substrings=["e5"])
            self.assertIn("e4_functional_coverage_deepseek", e1_e4_only)
            self.assertNotIn("pilot_e5_mutation_feedback_deepseek", e1_e4_only)
            self.assertNotIn("ab_clean3_e5_deepseek", e1_e4_only)

    def test_generate_mutants_avoids_nonblocking_ror_and_supports_air_ter(self):
        from scripts.generate_mutants import generate_candidate_mutants

        rtl = (
            "module m(input clk, input sel, input a, input b, output reg q, output y);\n"
            "  always @(posedge clk)\n"
            "    q <= sel ? a : b;\n"
            "  assign y = a;\n"
            "endmodule\n"
        )
        cands = generate_candidate_mutants(rtl)
        tags = {tag for _, _, tag, _ in cands}
        # Must never turn non-blocking assignment `<=` into `<`
        self.assertNotIn("ror_off_by_one_less_equal", tags)
        self.assertIn("ter_swap_ternary_branches", tags)
        self.assertIn("air_invert_assign_rhs", tags)
        self.assertIn("air_invert_nb_assign_rhs", tags)


if __name__ == "__main__":
    unittest.main()
