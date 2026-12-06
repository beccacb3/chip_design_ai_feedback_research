"""Tests for opt-in per-requirement testbench decomposition, deterministic combining,
and opt-in simulation CWD isolation."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from designs.standardize import load_design
from evaluation.simulation import compile_verilog, run_simulation
from framework.config import load_experiment
from framework.control_loop import run_design
from framework.feedback import combine_requirement_testbenches
from framework.models import LLMCall


TB_REQ_RESET = """`timescale 1ns/1ps
module tb_REQ_RESET;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        if (q !== 4'd0) $fatal(1, "FAIL: [REQ_RESET] q=%0d", q);
        $display("PASS: [REQ_RESET]");
        $finish;
    end
endmodule
"""

TB_REQ_INCREMENT_WEAK = """`timescale 1ns/1ps
module tb_REQ_INCREMENT;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        $finish;
    end
endmodule
"""

TB_REQ_INCREMENT_GOOD = """`timescale 1ns/1ps
module tb_REQ_INCREMENT;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        reset = 0; en = 1;
        @(posedge clk); #1;
        if (q !== 4'd1) $fatal(1, "FAIL: [REQ_INCREMENT] expected 1 got %0d", q);
        @(posedge clk); #1;
        if (q !== 4'd2) $fatal(1, "FAIL: [REQ_INCREMENT] expected 2 got %0d", q);
        $display("PASS: [REQ_INCREMENT]");
        $finish;
    end
endmodule
"""

TB_REQ_HOLD_GOOD = """`timescale 1ns/1ps
module tb_REQ_HOLD;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        reset = 0; en = 1;
        @(posedge clk); #1;
        en = 0;
        @(posedge clk); #1;
        if (q !== 4'd1) $fatal(1, "FAIL: [REQ_HOLD] expected 1 got %0d", q);
        $display("PASS: [REQ_HOLD]");
        $finish;
    end
endmodule
"""

TB_REQ_WRAP_GOOD = """`timescale 1ns/1ps
module tb_REQ_WRAP;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    integer i;
    counter4 dut (.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        @(posedge clk); #1;
        reset = 0; en = 1;
        for (i = 0; i < 16; i = i + 1) @(posedge clk);
        #1;
        if (q !== 4'd0) $fatal(1, "FAIL: [REQ_WRAP] expected 0 got %0d", q);
        $display("PASS: [REQ_WRAP]");
        $finish;
    end
endmodule
"""


class PerRequirementFilesTests(unittest.TestCase):
    def test_combine_single_file_returns_verbatim(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        combined = combine_requirement_testbenches(design, {"REQ_RESET": TB_REQ_RESET})
        self.assertEqual(combined, TB_REQ_RESET)

    def test_combine_multiple_files_compiles_passes_golden_and_kills_mutants(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        combined = combine_requirement_testbenches(
            design,
            {
                "REQ_RESET": TB_REQ_RESET,
                "REQ_INCREMENT": TB_REQ_INCREMENT_GOOD,
                "REQ_HOLD": TB_REQ_HOLD_GOOD,
                "REQ_WRAP": TB_REQ_WRAP_GOOD,
            },
        )
        self.assertIn("module counter4_combined_tb;", combined)
        self.assertIn("tb_REQ_RESET u_REQ_RESET();", combined)
        self.assertIn("tb_REQ_WRAP u_REQ_WRAP();", combined)

        with TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            tb_file = tmp_dir / "combined_tb.sv"
            tb_file.write_text(combined)
            rtl = [Path(p) for p in design.golden_rtl]

            # Golden passes
            out_bin = tmp_dir / "golden.out"
            ok, diag = compile_verilog([*rtl, tb_file], out_bin, args=["-g2012"])
            self.assertTrue(ok, f"Combined TB failed to compile:\n{diag}")
            passed, stdout, stderr = run_simulation(out_bin, timeout_s=10, isolate_cwd=True)
            self.assertTrue(passed, f"Combined TB failed on golden:\n{stdout}\n{stderr}")
            self.assertIn("ALL TESTS PASSED", stdout)

            # Mutants fail (killed by combined TB)
            for rel_m in design.golden_mutants:
                m_bin = tmp_dir / f"{Path(rel_m).stem}.out"
                m_ok, _ = compile_verilog([Path(rel_m), tb_file], m_bin, args=["-g2012"])
                self.assertTrue(m_ok)
                m_pass, m_out, _ = run_simulation(m_bin, timeout_s=10, isolate_cwd=True)
                self.assertFalse(m_pass, f"Combined TB failed to kill {rel_m}")
                self.assertIn("FAIL:", m_out)

    def test_run_design_per_requirement_files_only_repairs_failures(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        config = load_experiment("configs/experiments/r1_single_file/e4_functional_coverage.yaml")
        config.feedback.per_requirement_files = True
        config.max_iterations = 2

        repaired_reqs: list[str] = []

        def fake_llm(model, messages, seed=None):
            prompt = "\n".join(m["content"] for m in messages)
            if "Target Requirement Group (Standalone Testbench)" in prompt and "REQ_RESET" in prompt and len(messages) == 1:
                resp = f"```systemverilog\n{TB_REQ_RESET}\n```"
            elif "Target Requirement Group (Standalone Testbench)" in prompt and "REQ_INCREMENT" in prompt and len(messages) == 1:
                resp = f"```systemverilog\n{TB_REQ_INCREMENT_WEAK}\n```"
            elif "Target Requirement Group (Standalone Testbench)" in prompt and "REQ_HOLD" in prompt and len(messages) == 1:
                resp = f"```systemverilog\n{TB_REQ_HOLD_GOOD}\n```"
            elif "Target Requirement Group (Standalone Testbench)" in prompt and "REQ_WRAP" in prompt and len(messages) == 1:
                resp = f"```systemverilog\n{TB_REQ_WRAP_GOOD}\n```"
            else:
                # Repair turn: record which requirement was repaired
                for rid in ("REQ_RESET", "REQ_INCREMENT", "REQ_HOLD", "REQ_WRAP"):
                    if f"`[{rid}]`" in prompt:
                        repaired_reqs.append(rid)
                if "Using your explanation above" not in messages[-1]["content"]:
                    resp = "Root cause: en was never driven high in tb_REQ_INCREMENT."
                else:
                    resp = f"```systemverilog\n{TB_REQ_INCREMENT_GOOD}\n```"
            return LLMCall(
                model=model.model_id,
                prompt=prompt[:200],
                response=resp,
                prompt_tokens=50,
                completion_tokens=40,
                cost_usd=0.0001,
                wall_time_s=0.05,
            )

        with TemporaryDirectory() as tmp:
            trial_dir = Path(tmp) / "counter4__seed0"
            design_run, eval_res = run_design(config, design, seed=0, design_run_dir=trial_dir, llm_fn=fake_llm)

            # REQ_RESET, REQ_HOLD, REQ_WRAP passed on iter_0 and MUST NOT be repaired!
            self.assertNotIn("REQ_RESET", repaired_reqs)
            self.assertNotIn("REQ_HOLD", repaired_reqs)
            self.assertNotIn("REQ_WRAP", repaired_reqs)
            self.assertIn("REQ_INCREMENT", repaired_reqs)

            # Per-requirement files exist on disk AND final/testbench.sv is the combined file
            self.assertTrue((trial_dir / "iterations/iter_0/req_tbs/tb_REQ_RESET.sv").is_file())
            self.assertTrue((trial_dir / "iterations/iter_1/req_tbs/tb_REQ_INCREMENT.sv").is_file())
            self.assertTrue((trial_dir / "final/testbench.sv").is_file())

            self.assertTrue(design_run.final_passed)
            self.assertTrue(eval_res.compiles)
            self.assertTrue(eval_res.golden_rtl_passed)
            self.assertEqual(eval_res.functional_coverage_score, 1.0)
            self.assertEqual(eval_res.mutation_score, 1.0)

    def test_opt_in_isolate_cwd(self):
        tb_src = """`timescale 1ns/1ps
module dump_tb;
    initial begin
        $dumpfile("isolated_test_artifact.vcd");
        $dumpvars(0, dump_tb);
        #5;
        $display("PASS");
        $finish;
    end
endmodule
"""
        with TemporaryDirectory() as tmp:
            work = Path(tmp) / "sub_sim"
            work.mkdir()
            tb = work / "dump_tb.sv"
            tb.write_text(tb_src)
            out_bin = work / "dump.out"
            ok, diag = compile_verilog([tb], out_bin, args=["-g2012"])
            self.assertTrue(ok, diag)

            passed, stdout, _ = run_simulation(out_bin, timeout_s=10, isolate_cwd=True)
            self.assertTrue(passed, stdout)
            self.assertTrue((work / "isolated_test_artifact.vcd").is_file())
            self.assertFalse((Path.cwd() / "isolated_test_artifact.vcd").exists())

    def test_yaml_preset_loads_opt_in_flags(self):
        cfg = load_experiment("tests/smoke/configs/experiments/smoke_e4_per_req_deepseek.yaml")
        self.assertTrue(cfg.feedback.decompose_requirements)
        self.assertTrue(cfg.feedback.per_requirement_files)
        self.assertTrue(cfg.simulation.isolate_cwd)

        baseline = load_experiment("configs/experiments/r1_single_file/e4_functional_coverage_deepseek.yaml")
        self.assertTrue(baseline.feedback.decompose_requirements)
        self.assertFalse(baseline.feedback.per_requirement_files)
        self.assertFalse(baseline.simulation.isolate_cwd)

    def test_per_requirement_regression_rollback_preserves_valid_file(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        config = load_experiment("tests/smoke/configs/experiments/smoke_e4_per_req_deepseek.yaml")
        config.max_iterations = 2

        def fake_llm(model, messages, seed=None):
            prompt = "\n".join(m["content"] for m in messages)
            if len(messages) == 1:
                if "REQ_RESET" in prompt:
                    resp = f"```systemverilog\n{TB_REQ_RESET}\n```"
                elif "REQ_INCREMENT" in prompt:
                    resp = f"```systemverilog\n{TB_REQ_INCREMENT_WEAK}\n```"
                elif "REQ_HOLD" in prompt:
                    resp = f"```systemverilog\n{TB_REQ_HOLD_GOOD}\n```"
                else:
                    resp = f"```systemverilog\n{TB_REQ_WRAP_GOOD}\n```"
            elif "Using your explanation above" not in messages[-1]["content"]:
                resp = "Root cause: missing increment."
            else:
                # Deliberately return invalid syntax to verify rollback preserves WEAK (compiling) TB!
                resp = "```systemverilog\nmodule tb_REQ_INCREMENT; BROKEN SYNTAX !!! endmodule\n```"
            return LLMCall(
                model=model.model_id,
                prompt=prompt[:120],
                response=resp,
                prompt_tokens=20,
                completion_tokens=20,
                cost_usd=0.0,
                wall_time_s=0.01,
            )

        with TemporaryDirectory() as tmp:
            trial_dir = Path(tmp) / "counter4__seed0"
            _, eval_res = run_design(config, design, seed=0, design_run_dir=trial_dir, llm_fn=fake_llm)
            # Broken repair must be rolled back so the combined final testbench still compiles & passes golden!
            saved_inc = (trial_dir / "iterations/iter_1/req_tbs/tb_REQ_INCREMENT.sv").read_text()
            self.assertNotIn("BROKEN SYNTAX", saved_inc)
            self.assertTrue(eval_res.compiles)
            self.assertTrue(eval_res.golden_rtl_passed)

    def test_cli_resume_auto_archive_flag_parsing(self):
        from unittest.mock import patch
        from framework import control_loop as loop

        with patch.object(loop, "run_experiment") as mock_run:
            with patch("sys.argv", ["control_loop", "--resume", "cfg.yaml", "runs/r1"]):
                rc = loop.main()
            self.assertEqual(rc, 0)
            mock_run.assert_called_once_with("cfg.yaml", resume=Path("runs/r1"), auto_archive=False)

        with patch.object(loop, "run_experiment") as mock_run:
            with patch("sys.argv", ["control_loop", "--resume", "cfg.yaml", "runs/r1", "--auto-archive"]):
                rc = loop.main()
            self.assertEqual(rc, 0)
            mock_run.assert_called_once_with("cfg.yaml", resume=Path("runs/r1"), auto_archive=True)

    def test_probe_cache_invalidates_when_testbench_overwritten_in_same_iter_dir(self):
        from evaluation.testbench import check_req_functional_coverage
        from framework.models import SimulationConfig, TestingConfig

        design = load_design(Path("tests/smoke/designs/counter4"))
        sim = SimulationConfig(name="iverilog", tool="iverilog", timeout_s=10)
        cfg = TestingConfig(name="req_functional_coverage")

        with TemporaryDirectory() as tmp:
            iter_dir = Path(tmp) / "iter_1"
            iter_dir.mkdir(parents=True)
            tb_path = iter_dir / "testbench.sv"

            # First write: weak TB (hits only reset, misses increment/wrap)
            tb_path.write_text(TB_REQ_INCREMENT_WEAK)
            r1 = check_req_functional_coverage(design, tb_path, iter_dir, sim, cfg)
            self.assertLess(r1.details["functional_coverage_score"], 1.0)

            # Second write in the SAME iter_dir: full TB (must invalidate .probe_cache.json!)
            tb_path.write_text(TB_REQ_WRAP_GOOD)
            r2 = check_req_functional_coverage(design, tb_path, iter_dir, sim, cfg)
            self.assertGreater(
                r2.details["functional_coverage_score"],
                r1.details["functional_coverage_score"],
            )

    def test_combine_halts_early_finish_and_resets_default_nettype(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        tb_early = """`default_nettype none
module tb_a;
    reg clk = 0, reset = 1, en = 0;
    wire [3:0] q;
    counter4 dut(.clk(clk), .reset(reset), .en(en), .q(q));
    always #5 clk = ~clk;
    initial begin
        #12;
        if (q !== 4'd0) $fatal(1, "FAIL: [REQ_RESET] bad");
        $display("PASS: [REQ_RESET]");
        $finish;
        $fatal(1, "FAIL: [REQ_RESET] fell through past $finish!");
    end
endmodule
"""
        combined = combine_requirement_testbenches(
            design,
            {"REQ_RESET": tb_early, "REQ_HOLD": TB_REQ_HOLD_GOOD},
        )
        self.assertIn("`default_nettype wire", combined)
        with TemporaryDirectory() as tmp:
            tb_file = Path(tmp) / "combined.sv"
            tb_file.write_text(combined)
            sim_bin = Path(tmp) / "sim.out"
            ok, diag = compile_verilog(
                [Path(p) for p in design.golden_rtl] + [tb_file], sim_bin
            )
            self.assertTrue(ok, f"Combined TB failed to compile:\n{diag}")
            passed, stdout, stderr = run_simulation(sim_bin, timeout_s=10)
            self.assertTrue(passed, f"Early $finish fell through:\n{stdout}\n{stderr}")
            self.assertIn("ALL TESTS PASSED", stdout)

    def test_reevaluate_run_skips_archived_incomplete_trials(self):
        import json
        import yaml
        from dataclasses import asdict
        from framework.control_loop import reevaluate_run

        design = load_design(Path("tests/smoke/designs/counter4"))
        config = load_experiment("tests/smoke/configs/experiments/smoke_e4_per_req_deepseek.yaml")

        with TemporaryDirectory() as tmp:
            run_root = Path(tmp) / "run"
            run_root.mkdir()
            (run_root / "config.yaml").write_text(yaml.safe_dump(asdict(config), sort_keys=False))

            # Valid trial
            valid_dir = run_root / "counter4__seed0"
            (valid_dir / "final").mkdir(parents=True)
            (valid_dir / "final/testbench.sv").write_text(TB_REQ_WRAP_GOOD)
            run_payload = {
                "design": design.name,
                "seed": 0,
                "iterations": [],
                "final_testbench": "final/testbench.sv",
                "final_passed": True,
                "total_tokens": 100,
                "num_llm_calls": 1,
                "total_cost_usd": 0.001,
                "llm_wall_time_s": 0.1,
                "sim_wall_time_s": 0.1,
            }
            (valid_dir / "run.json").write_text(json.dumps(run_payload))

            # Archived incomplete trial that also has a stale run.json
            inc_dir = run_root / "counter4__seed0__incomplete_20261201_000000"
            (inc_dir / "final").mkdir(parents=True)
            (inc_dir / "final/testbench.sv").write_text(TB_REQ_INCREMENT_WEAK)
            (inc_dir / "run.json").write_text(json.dumps(run_payload))

            summary = reevaluate_run(run_root)
            self.assertEqual(summary["num_trials"], 1)

    def test_build_report_ignores_non_experiment_summary_json(self):
        import json
        from evaluation.report import build_report

        with TemporaryDirectory() as tmp:
            runs_root = Path(tmp)
            # Non-experiment list-formatted summary (e.g. reference_validation)
            ref_dir = runs_root / "reference_validation" / "2026-12-01_000000"
            ref_dir.mkdir(parents=True)
            (ref_dir / "summary.json").write_text(json.dumps([{"design": "crc_7"}]))

            # Standard experiment summary
            exp_dir = runs_root / "pilot_e4" / "2026-12-01_000001_abc1234"
            exp_dir.mkdir(parents=True)
            (exp_dir / "summary.json").write_text(json.dumps({
                "experiment": "pilot_e4",
                "model": "deepseek/deepseek-v4-flash-0731",
                "num_trials": 1,
                "golden_rtl_acceptance_rate": 1.0,
                "false_positive_rate": 0.0,
                "false_positive_trials": 1,
                "avg_mutation_score": 1.0,
                "mutation_trials": 1,
                "avg_code_coverage": 1.0,
                "code_coverage_trials": 1,
                "avg_req_group_coverage": 1.0,
                "req_group_coverage_trials": 1,
                "avg_functional_coverage": 1.0,
                "functional_coverage_trials": 1,
                "avg_missed_scenarios_vs_golden": 0.0,
                "reference_comparison_trials": 1,
                "avg_turns": 1.0,
                "total_llm_calls": 1,
                "total_tokens": 100,
                "total_cost_usd": 0.001,
                "total_sim_wall_time_s": 0.1,
            }))

            table = build_report(runs_root)
            self.assertIn("| pilot_e4 |", table)

    def test_select_combinable_tbs_prefers_compiling_when_none_pass_golden(self):
        from framework.control_loop import _select_combinable_tbs
        from framework.models import CheckResult

        req_tbs = {"REQ_A": "good_compile_bad_sim", "REQ_B": "broken_syntax"}
        req_checks = {
            "REQ_A": [
                CheckResult("compile", True, "ok"),
                CheckResult("simulate", False, "fail"),
            ],
            "REQ_B": [
                CheckResult("compile", False, "syntax error"),
            ],
        }
        selected = _select_combinable_tbs(req_tbs, req_checks)
        self.assertEqual(list(selected.keys()), ["REQ_A"])

    def test_per_req_truncation_recovers_with_conciseness_nudge(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        config = load_experiment("tests/smoke/configs/experiments/smoke_e4_per_req_deepseek.yaml")
        config.max_iterations = 1

        req_attempts = {"REQ_RESET": 0}

        def fake_llm(model, messages, seed=None):
            prompt = "\n".join(m["content"] for m in messages)
            if "REQ_RESET" in prompt:
                req_attempts["REQ_RESET"] += 1
                if req_attempts["REQ_RESET"] <= 2:
                    raise RuntimeError("Incomplete model response: length")
                self.assertIn("concise, compact SystemVerilog testbench", prompt)
                resp = f"```systemverilog\n{TB_REQ_RESET}\n```"
            elif "REQ_INCREMENT" in prompt:
                resp = f"```systemverilog\n{TB_REQ_INCREMENT_GOOD}\n```"
            elif "REQ_HOLD" in prompt:
                resp = f"```systemverilog\n{TB_REQ_HOLD_GOOD}\n```"
            else:
                resp = f"```systemverilog\n{TB_REQ_WRAP_GOOD}\n```"
            return LLMCall(
                model=model.model_id,
                prompt=prompt[:200],
                response=resp,
                prompt_tokens=50,
                completion_tokens=40,
                cost_usd=0.0001,
                wall_time_s=0.05,
            )

        with TemporaryDirectory() as tmp:
            trial_dir = Path(tmp) / "counter4__seed0"
            design_run, eval_res = run_design(
                config, design, seed=0, design_run_dir=trial_dir, llm_fn=fake_llm
            )
            self.assertEqual(req_attempts["REQ_RESET"], 3)
            self.assertTrue(eval_res.golden_rtl_passed)
            self.assertTrue(design_run.final_passed)

    def test_per_req_persistent_truncation_does_not_abort_design(self):
        design = load_design(Path("tests/smoke/designs/counter4"))
        config = load_experiment("tests/smoke/configs/experiments/smoke_e4_per_req_deepseek.yaml")
        config.max_iterations = 2

        def fake_llm(model, messages, seed=None):
            prompt = "\n".join(m["content"] for m in messages)
            if "REQ_WRAP" in prompt:
                raise RuntimeError("Incomplete model response: length")
            if "REQ_RESET" in prompt:
                resp = f"```systemverilog\n{TB_REQ_RESET}\n```"
            elif "REQ_INCREMENT" in prompt:
                resp = f"```systemverilog\n{TB_REQ_INCREMENT_GOOD}\n```"
            else:
                resp = f"```systemverilog\n{TB_REQ_HOLD_GOOD}\n```"
            return LLMCall(
                model=model.model_id,
                prompt=prompt[:200],
                response=resp,
                prompt_tokens=50,
                completion_tokens=40,
                cost_usd=0.0001,
                wall_time_s=0.05,
            )

        with TemporaryDirectory() as tmp:
            trial_dir = Path(tmp) / "counter4__seed0"
            design_run, eval_res = run_design(
                config, design, seed=0, design_run_dir=trial_dir, llm_fn=fake_llm
            )
            # Design finishes cleanly instead of crashing the experiment loop.
            self.assertTrue(eval_res.compiles)
            self.assertTrue((trial_dir / "final/testbench.sv").is_file())
            self.assertFalse(design_run.final_passed)


if __name__ == "__main__":
    unittest.main()
