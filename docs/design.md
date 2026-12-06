# Framework Design & Architecture

This repository implements the experimental pipeline specified in the **Phase 2\_3 Research Ideation Report**: isolating how increasingly localized, requirement-specific feedback (`E1` → `E4`), modular per-requirement testbench decomposition (`R2`), and model capability tier (`R3`) impact the specification fidelity, fault-detection effectiveness, and computational cost of LLM-generated hardware testbenches.

---

## 1. Agent Architecture & Feedback Loop (Proposal §2.1–§2.3)

Every experiment runs the same deterministic single-agent refinement pipeline (`framework/control_loop.py`) at `temperature=0` and `seed=0` using Icarus Verilog (`iverilog` / `vvp`) for compilation and simulation:

1. **Initial Generation (Iteration 0):** The LLM receives the natural-language design specification (`spec.md`), DUT port interface, and consistent system prompt (`prompts/generate_testbench.md`) to generate SystemVerilog testbench code.
2. **In-Loop Verification & Feedback Collection:** The framework runs only the checks configured in `config.testing` (e.g., `compile`, `simulate`, `requirement_groups`, `req_code_coverage`, `req_functional_coverage`). Compilation and golden-simulation failures are prioritized before coverage diagnostics.
3. **Standardized Feedback & Bounded Refinement:** Failing checks are formatted via `framework/feedback.py` into compact canonical diagnostics (`feedback.md`), and the agent refines the testbench (`prompts/fix_testbench.md`) using bounded prompt context (specification + latest snapshot + diagnostics) up to `max_iterations` and `max_repairs`.
4. **Final Held-Out Evaluation (§4.1):** After the loop terminates, `final/testbench.sv` is evaluated once against the complete 7-metric suite in [`configs/final_eval/standard.yaml`](../configs/final_eval/standard.yaml), including held-out RTL mutants (`golden/mutants/`) never exposed during refinement.

### Experimental Matrix (Proposal §2.3)

| Experiment Group | Config Folder | Mode & Budgets | Feedback Ladder | Models Evaluated |
| :--- | :--- | :--- | :--- | :--- |
| **R1 (§2.3.1)** | [`configs/experiments/r1_single_file/`](../configs/experiments/r1_single_file/) | Monolithic single `testbench.sv`; `max_iterations=5`, `max_repairs=4` | **E1** `[compile, simulate]` → **E2** `+ requirement_groups` → **E3** `+ req_code_coverage` → **E4** `+ req_functional_coverage` | `deepseek/deepseek-v4-flash-0731` (`fixme30`) |
| **R2 (§2.3.2)** | [`configs/experiments/r2_per_requirement/`](../configs/experiments/r2_per_requirement/) | Modular isolated `tb_<REQ_ID>.sv` per requirement group (`per_requirement_files: true`, `isolate_cwd: true`); `max_iterations=3`, `max_repairs=max(4, 2X)`; passing files frozen and stitched into `final/testbench.sv` | **E2 → E3 → E4** (E1 excluded: requires requirement-group decomposition) | `deepseek/deepseek-v4-flash-0731` (`fixme30`) |
| **R3 (§2.3.3)** | [`configs/experiments/r3_cross_model/`](../configs/experiments/r3_cross_model/) | Repeats full R1 (single-file E1–E4) + R2 (modular E2–E4) ladder across capability tiers | **Single E1–E4** + **Modular E2–E4** | `openai/gpt-4o-mini` (`fixme30`), `deepseek/deepseek-v4-pro` (`fixme30`, `reasoning.enabled=false`), `anthropic/claude-sonnet-5.5` ([`fixme15`](../configs/designs/fixme15.yaml), `reasoning.effort="low"`) |

> **Reasoning-Token Controls (`framework/llm.py`):** OpenRouter's reasoning-enabled endpoints can exhaust the `max_tokens=16384` completion budget on hidden reasoning traces before emitting SystemVerilog. `framework/llm.py` explicitly sets `reasoning: {"enabled": false}` for DeepSeek models and caps `reasoning: {"effort": "low"}` for mandatory-reasoning Claude Sonnet 5.5 endpoints (verified in `tests/test_api_safeguards.py` and `tests/test_api_retries.py`).

---

## 2. Standardized Final Evaluation Stage (Proposal §4.1.1 – §4.1.7)

Separate from in-loop feedback, every finished testbench (`final/testbench.sv`) is graded on all seven metrics defined in [`configs/final_eval/standard.yaml`](../configs/final_eval/standard.yaml):

1. **`golden_tb_comparison` (§4.1.1 FixMe Golden Testbenches):** compares functional coverage and counts missed scenarios relative to `golden/tb/` (plus extra valid scenarios covered beyond `golden/tb/`).
2. **`mutation_testing` (§4.1.2 Mutation Testing):** runs golden-accepted testbenches against held-out rule-based RTL mutants in `golden/mutants/` (86 across `fixme30`; 43 across `fixme15`), reporting both conditional valid-trial mutation score and overall mutants killed.
3. **`golden_rtl_acceptance` (§4.1.3 Golden RTL Acceptance):** simulates `final/testbench.sv` against known-good `golden/rtl/` and separately reports golden acceptance rate and operational false-positive rate (distinguishing compile failures and timeouts from functional rejections).
4. **`computational_cost` (§4.1.4 Computational Cost):** records refinement turns, LLM API calls, total tokens, USD spend, cost per golden-accepted testbench, LLM wall time, and simulation wall time.
5. **`code_coverage` (§4.1.5 Requirement-Mapped Code Coverage):** measures RTL statement coverage over requirement-mapped lines via instrumented simulation.
6. **`requirement_group_coverage` (§4.1.6 Requirement Group Coverage):** tracks the fraction of specification requirement groups exercised during simulation.
7. **`functional_coverage` (§4.1.7 Functional Coverage):** evaluates specification-derived boolean coverpoints and cross conditions collected from Icarus Verilog simulation traces.

---

## 3. Repository Layout

```text
Dockerfile                  Python 3.12 + iverilog + verilator + git runtime environment
Makefile                    Named workflows: image, shell, check, show-config, test, run, eval, report
requirements.txt            pyyaml>=6
benchmark_screening.csv     Screening metadata generated by scripts/screen_fixme.py

configs/
  experiments/
    README.md               Proposal-aligned config index (§2.3)
    r1_single_file/         R1 single-file E1–E4 templates + DeepSeek V4 Flash configs
    r2_per_requirement/     R2 modular per-requirement E2–E4 DeepSeek V4 Flash configs
    r3_cross_model/         R3 21 cross-model configs: r3a_gpt4o_mini/, r3b_deepseek_pro/, r3c_claude_sonnet_5_5/
    profiles/               Reusable multi-parent `extends:` profiles for modular runs
    pilots/ & smoke/        Minimal 1–3 design fixtures used by the unit test suite
    exploratory_e5/         Optional post-proposal E5 disjoint mutation-feedback configs (not in R1–R3 tables)
  models/                   base.yaml + deepseek_v4_flash, deepseek_v4_pro, claude_sonnet_5_5, gpt4o_mini (plus gpt4o, gemini_flash_lite test fixtures)
  designs/                  fixme30.yaml (30 designs), fixme15.yaml (15 stratified designs), plus examples/pilot/smoke test sets
  simulation/               iverilog.yaml, iverilog_isolated.yaml (`isolate_cwd: true`)
  testing/                  compile, simulate, requirement_groups, req_code_coverage, req_functional_coverage, req_mutation_testing
  feedback/                 e1_monolithic, e2_requirement_groups, e2_per_requirement_files (`per_requirement_files: true`)
  final_eval/               standard.yaml (Section 4.1.1 – 4.1.7 evaluation suite)

prompts/                    generate_testbench.md, fix_testbench.md, find_root_cause.md, decompose_spec.md

designs/                    Ground-truth benchmark inputs (read-only during experiments)
  standardize.py            Validates design directory schema (`make check`)
  fixme/<name>/             30 FixMe-30 designs (plus `mux`, `syncrstz` unit-test fixtures)
    design.yaml             Design metadata (name, top_module, original_name, complexity level)
    requirements.yaml       Validated requirement groups, RTL line mappings, and functional coverpoints
    spec.md                 Unmodified natural-language specification
    golden/
      rtl/                  Unmodified reference Verilog RTL
      tb/                   Validated self-checking reference testbench
      mutants/              Held-out compile-verified rule-based RTL mutants
    feedback_mutants/       Disjoint mutant set for optional post-proposal E5 extension

framework/                  Config-driven agent loop & LLM integration
  models.py                 Shared dataclasses (contracts across framework & evaluation)
  config.py                 YAML loader with multi-parent `extends:` resolution (`python3 -m framework.config`)
  control_loop.py           Single-file & modular per-requirement loop, resume/auto-archive, and final eval
  llm.py                    OpenRouter client, retries, reasoning controls, budget caps, and JSONL usage logging
  testing.py                Composes `config.testing` (in-loop) and `config.final_eval` (final stage)
  feedback.py               Formats CheckResults into feedback.md and builds bounded prompts

evaluation/                 Simulation, instrumentation, verification checks, and reporting
  simulation.py             Runs iverilog and vvp with default 1ns/1ps timescale and optional isolated CWD
  failure_detection.py      Canonical detection of compile errors, timeouts, $fatal/$error, and assertion failures
  testbench.py              In-loop & final checks (compile, simulate, requirement groups, code/func cov, mutations)
  final.py                  Final-only metrics (golden TB comparison, golden RTL acceptance, computational cost)
  report.py                 Recursively aggregates summary.json across runs/ into Markdown tables (`make report`)

reference_validation/       §4.1.1 reference testbench validation scripts, runtime controls, and known_discrepancies/
scripts/                    Utilities: screen_fixme.py, decompose_validated.py, validate_requirements.py, generate_mutants.py
docs/                       design.md, experiment_results.md, fixme30_issues.md, refinement_strategies.md
runs/                       Committed artifacts for all 28 R1/R2/R3 runs + reference validation (`runs/README.md`)
tests/                      19 unit/integration test modules (98 tests via `make test`)
```
