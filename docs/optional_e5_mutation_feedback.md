# Optional Experiment 5 (E5): Composable Black-Box Mutation Feedback

> **Modular / Opt-In Design**: E5 is completely decoupled from the frozen E1–E4 baseline suite. Zero E1–E4 configs, prompts, or `golden/mutants/` files depend on E5, and it can be excluded from reports, runs, or the paper without side effects.

## What E5 Adds

- **Composable Check**: [`configs/testing/req_mutation_testing.yaml`](../configs/testing/req_mutation_testing.yaml) (`check_req_mutation_testing` in [`evaluation/testbench.py`](../evaluation/testbench.py)).
  - Runs only against each design's disjoint `feedback_mutants/` pool (never held-out `golden/mutants/`).
  - Maps surviving feedback mutants internally to `requirements.yaml` groups and reports black-box per-requirement survival counts without leaking RTL diffs or mutant filenames.
  - Works with both single-file E4 and `per_requirement_files: true`.
- **Audited 30/30 Disjoint Feedback Mutant Pool**:
  - Generated via `python3 scripts/generate_mutants.py --pool feedback`, which enforces compile validity, SHA-256 disjointness from `golden/mutants/`, and **explicit killability by each design's golden reference testbench** (eliminating equivalent / dead-code mutants).
  - Verified across all 30 FixMe-30 designs: **85/85 feedback mutants killed by golden TBs, 0 invalid, 0 inconclusive, 0 overlaps with `golden/mutants/`**.
- **Optional Experiment Configs**:
  - [`configs/experiments/e5_mutation_feedback.yaml`](../configs/experiments/e5_mutation_feedback.yaml) / `e5_mutation_feedback_deepseek.yaml` / `pilot_e5_mutation_feedback_deepseek.yaml`
  - [`configs/experiments/optional_e5/ab_clean3_e5_deepseek.yaml`](../configs/experiments/optional_e5/ab_clean3_e5_deepseek.yaml)
  - [`configs/experiments/optional_e5/ab_clean3_e5_per_req_deepseek.yaml`](../configs/experiments/optional_e5/ab_clean3_e5_per_req_deepseek.yaml)
  - [`configs/experiments/optional_e5/e5_per_req_mutation_feedback_deepseek.yaml`](../configs/experiments/optional_e5/e5_per_req_mutation_feedback_deepseek.yaml)
  - [`configs/experiments/optional_e5/case_study_ziptimer_e5_deepseek.yaml`](../configs/experiments/optional_e5/case_study_ziptimer_e5_deepseek.yaml)

## Initial Validation & Pilot Results (2026-12-03)

- **Test Suite**: 82/82 tests pass inside `spec-fidelity` Docker (`unittest discover -s tests`), including `tests/test_mutation_feedback.py` and `designs/standardize.py check` (33/33 designs, 0 problems).
- **Pilot (`pilot_e5_mutation_feedback_deepseek`)**:
  - `raminfr`: golden accepted, **2/2 feedback mutants killed**, **100% held-out golden mutation kill**, 100% code/req/func coverage on turn 1 (`$0.0215` total across all 3 pilot designs).
  - `uart_rxsm` and `async_fifo`: exhausted the 4-repair budget on golden validity due to documented FixMe-30 spec–RTL mismatches (matching `pilot_e4_functional_coverage_deepseek`).
- **Diagnostic Check on E4's `ziptimer` Final Testbench**:
  - In `e4_functional_coverage_deepseek`, `ziptimer` achieved **100% code + 100% functional coverage** yet only **33% (1/3) held-out golden mutation kill**.
  - Evaluating that exact E4 testbench with `check_req_mutation_testing` (disjoint `feedback_mutants/` only) immediately caught the assertion gap (`2/3` caught, `67%`) and localized it black-box to `[REQ_RUNNING_CONTROL]` without touching held-out `golden/mutants/`.
- **Observed DeepSeek V4 Flash Blocker (Not E5-Specific)**:
  - On `dp_mux2es` (during `ab_clean3_e5*`, mirroring the earlier `crc_7` crash in `e4_per_req_fixme30`), `deepseek/deepseek-v4-flash-0731` hit `finish_reason: length` (16,384 completion tokens with `reasoning_tokens: 0`) twice in a row under identical `temperature=0.0, seed=0` retry settings.

## How to Omit / Exclude E5 Completely

If you decide not to include E5 in the final evaluation or paper:

1. **Generate E1–E4-only tables** (no deletions required):
   ```bash
   python3 -m evaluation.report runs/ --exclude e5
   ```
2. **Or leave E5 unmerged / remove its isolated files**:
   - Delete `configs/experiments/optional_e5/`, `configs/experiments/*e5*.yaml`, and `configs/testing/req_mutation_testing.yaml`
   - Optionally delete `designs/fixme/*/feedback_mutants/` and `runs/*e5*`
   - Baseline E1–E4 configs, `golden/mutants/`, and final evaluation (§4.1.1–§4.1.7) remain 100% intact.
