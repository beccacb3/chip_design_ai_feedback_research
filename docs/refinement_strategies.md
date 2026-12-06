# Testbench Refinement & Regression Mitigation Strategies

## 1. Motivation: Monolithic Regression Collapse (R1 Findings)

In the baseline single-file experiments (**R1**, `deepseek/deepseek-v4-flash-0731` across all 30 `fixme30` designs), compilation succeeded on 90.0%–93.3% of designs, yet golden RTL acceptance plateaued low and failed completely on Level 3 designs (0/10 across E1–E4):

- **R1E1 (Monolithic):** 5/30 acceptance (16.7%; L1: 5/10, L2: 0/10, L3: 0/10)
- **R1E2 (+ Requirement Groups):** 5/30 acceptance (16.7%; L1: 5/10, L2: 0/10, L3: 0/10)
- **R1E3 (+ Req. Code Coverage):** 7/30 acceptance (23.3%; L1: 6/10, L2: 1/10, L3: 0/10)
- **R1E4 (+ Functional Coverage):** 5/30 acceptance (16.7%; L1: 5/10, L2: 0/10, L3: 0/10)

The same monolithic collapse repeated across `gpt-4o-mini` (6.7%–13.3%, 0/10 on L2/L3) and `deepseek-v4-pro` (3.3%–16.7%, 0/10 on L3). Asking an LLM to rewrite an entire monolithic `testbench.sv` on each repair turn causes **regression oscillations**—fixes targeting one failing requirement or uncovered line routinely break previously passing assertions, timing, or syntax elsewhere in the file.

---

## 2. Implemented & Validated Mitigations (R2 & R3)

Three core strategies were implemented in the framework and empirically validated across all four model tiers (see [`docs/experiment_results.md`](experiment_results.md)):

### 2.1 Modular Per-Requirement Decomposition (`per_requirement_files: true`)
- **Mechanism:** Instead of regenerating one monolithic testbench, the framework generates a standalone `tb_<REQ_ID>.sv` file per specification requirement group, iterates only on failing groups (`max_iterations=3`, `max_repairs=max(4, 2X)`), freezes passing files to prevent cross-requirement regressions, and deterministically stitches all requirement modules into `final/testbench.sv`.
- **Empirical Impact:**
  - `deepseek-v4-flash` (`fixme30`): **16.7%–23.3% → 76.7%–83.3%** golden acceptance (+60–67 pts; 8/10 on L3), **39/86** mutants killed, and **-47%** cost per accepted testbench on E4 ($0.0725 → $0.0384).
  - `deepseek-v4-pro` (`fixme30`): **3.3%–16.7% → 80.0%–93.3%** golden acceptance, **44/86** mutants killed (**15/15 = 100%** on `fixme15`).
  - `gpt-4o-mini` (`fixme30`): **6.7%–13.3% → 70.0%–80.0%** golden acceptance (though with shallow assertions killing only 12–15/86 mutants).
  - `claude-sonnet-5.5` (`fixme15`): **66.7%–73.3% → 93.3%–100.0%** golden acceptance and **37/43 (86.0%)** mutants killed on Modular E3/E4.

### 2.2 Bounded Prompt Context & Canonical Diagnostics
- **Mechanism:** Rather than appending full multi-turn conversation logs and raw simulator output, repair prompts are bounded to the design specification, the latest testbench snapshot, and compact structured diagnostics produced by `evaluation/failure_detection.py` and `framework/feedback.py` (verified in `tests/test_bounded_context.py`).
- **Impact:** Stabilized token consumption per turn across 30-design modular runs and prevented context bloat on large L3 designs.

### 2.3 Reasoning-Token Budget Controls & Operational Isolation
- **Mechanism:** Explicit per-model reasoning controls in `framework/llm.py` (`reasoning.enabled=false` for DeepSeek models; `reasoning.effort="low"` for mandatory-reasoning Claude Sonnet 5.5) prevent hidden reasoning traces from starving the `max_tokens=16384` SystemVerilog output budget. Opt-in `isolate_cwd: true` (`configs/simulation/iverilog_isolated.yaml`) isolates `vvp` waveform/dump side effects per trial.
- **Impact:** Eliminated empty/truncated completions and reduced Claude Sonnet 5.5 run cost by ~3.4–5× while achieving 100% modular acceptance.

---

## 3. Remaining Failure Modes & Future Work

Our final 28-run evaluation highlights four high-value directions for future work (aligned with Section VII of the final report):

1. **Disjoint Black-Box Mutation Feedback (Optional E5):** Modular `gpt-4o-mini` achieves 80.0% golden acceptance yet kills only 12–15/86 mutants due to weak assertions. Preliminary infrastructure (`configs/experiments/exploratory_e5/`, `designs/fixme/*/feedback_mutants/`, `tests/test_mutation_feedback.py`) supports feeding strictly disjoint in-loop feedback mutants while keeping `golden/mutants/` held out for final evaluation.
2. **Hybrid Tiered Model Routing:** Generate the modular testbench suite with a low-cost model (`deepseek-v4-flash` at ~$0.96 per 30 designs) and escalate only failing or low-mutation requirement groups to a frontier model (`claude-sonnet-5.5`).
3. **Multi-Stage Sequential Refinement & Diff/AST Patching:** Separate syntax/acceptance gating from statement- and functional-coverage closure, or apply localized diff patches to avoid the minor E3 coverage-edit dip observed on `deepseek-v4-pro` (80.0% E3 vs. 93.3% E2 / 90.0% E4).
4. **Automated Spec–RTL Contradiction Detection & Industrial Simulators:** Flag specification ambiguities automatically (all modular `deepseek-v4-flash` failures occurred on the 19 audited issue designs in [`docs/fixme30_issues.md`](fixme30_issues.md)) and extend the simulator backend to Verilator or commercial SystemVerilog simulators for full SVA and native covergroup support.
