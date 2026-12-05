# chip_design_ai_feedback_research

A config-driven framework for evaluating how faithfully agent-generated hardware
testbenches follow their specifications across the 30-design FIXME benchmark suite.

## Project documents
- **Master Primary Document (Phase 2_3 Research Ideation Report):**
  [Google Doc](https://docs.google.com/document/d/1e-iE2tZ_PjXUmcsaox_FkN8hZUYj909ze8gNukg219E/edit?tab=t.0#heading=h.zbjs7zyhjnha)
- **Phase 2_2 State-of-the-Art Critique Report:**
  [Google Doc](https://docs.google.com/document/d/1cQSQqJEJlWYoiBCev0xtpvcPGk5M4IZyx0uO-MyA7vk/edit?tab=t.6xadbu25koxn#heading=h.qom2o355zw38)
- **Framework Design & Contracts:**
  [`docs/design.md`](docs/design.md) and [`framework/models.py`](framework/models.py)
- **Testbench Refinement & Regression Strategies:**
  [`docs/refinement_strategies.md`](docs/refinement_strategies.md)
- **FixMe-30 Benchmark Audit (Spec–RTL Discrepancies & RTL Quirks):**
  [`docs/fixme30_issues.md`](docs/fixme30_issues.md)
- **FixMe-30 Experimentation Results Summary:**
  [`docs/experiment_results.md`](docs/experiment_results.md)

## Benchmark Suite (`fixme30`)
All 30 benchmark designs under `designs/fixme/` include:
- `design.yaml` & `spec.md` — design metadata and natural-language specification
- `requirements.yaml` — validated requirement groups, RTL line mappings, and functional coverpoints
- `golden/rtl/` — reference Verilog RTL
- `golden/tb/<name>_tb.sv` — validated self-checking reference testbench (30/30 complete)
- `golden/mutants/` — compile-verified rule-based RTL mutants generated with [`scripts/generate_mutants.py`](scripts/generate_mutants.py)

## Quick start

```bash
pip install -r requirements.txt

# Check all designs under designs/ and validate the experiment config
make check

# Print the resolved ExperimentConfig (after `extends:` and file references)
make show-config CONFIG=configs/experiments/single_file/e4_functional_coverage.yaml

# Run the infrastructure test suite (simulation, testing/feedback, control loop, and LLM)
make test

# Run full Python unittest discovery (inside Docker image `spec-fidelity`)
python3 -m unittest discover -s tests

# Build the Docker environment (Python + iverilog + verilator)
make image
```

## Running & Resuming Experiments

```bash
# Run an experiment config
python3 -m framework.control_loop configs/experiments/single_file/e4_functional_coverage.yaml

# Run the opt-in per-requirement decomposed testbench + isolated simulation smoke test
python3 -m framework.control_loop configs/experiments/smoke/smoke_e4_per_req_deepseek.yaml

# Run E5 (composable black-box mutation feedback on disjoint feedback_mutants/, held-out golden/mutants/ in final eval)
python3 -m framework.control_loop configs/experiments/exploratory_e5/e5_mutation_feedback_deepseek.yaml

# Resume an interrupted run (strict by default; add --auto-archive to archive incomplete trials automatically)
python3 -m framework.control_loop --resume configs/experiments/single_file/e4_functional_coverage.yaml runs/<group>/<exp>/<ts>_<sha>
python3 -m framework.control_loop --resume configs/experiments/single_file/e4_functional_coverage.yaml runs/<group>/<exp>/<ts>_<sha> --auto-archive

# Re-run only the Section 4.1 final evaluation stage on a saved run
python3 -m framework.control_loop --eval-only runs/<group>/<exp>/<ts>_<sha>
```

## Optional Framework Flags

All hardening and experimental decomposition features are **opt-in** so baseline E1–E4 runs remain reproducible:

| Flag / Setting | Where Configured | Default | Description |
| :--- | :--- | :---: | :--- |
| `per_requirement_files` | `configs/feedback/*.yaml` (`FeedbackConfig`) | `false` | When `true` (with `decompose_requirements: true`), generates a standalone `tb_<REQ_ID>.sv` per requirement group, freezes passing files while iterating only on failing ones, and deterministically combines them into a single `final/testbench.sv` (leaving single-file outputs unchanged). |
| `isolate_cwd` | `configs/simulation/*.yaml` (`SimulationConfig`) | `false` | When `true`, runs `vvp` inside the binary's temp/iteration folder so generated `.vcd`/dump artifacts do not clutter the repository root. |
| `req_mutation_testing` | `configs/testing/req_mutation_testing.yaml` (composable check) | opt-in | Adds black-box, requirement-localized mutation feedback using **only** the disjoint `feedback_mutants/` pool (never held-out `golden/mutants/`). Composes with E1–E4 or `per_requirement_files` (see `configs/experiments/exploratory_e5/e5_mutation_feedback*.yaml`). |
| `--auto-archive` | CLI flag on `--resume` | `false` | Automatically renames and archives incomplete trial folders before re-running them on resume instead of aborting. |
| `LLM_BUDGET_USD` | Environment variable | unset | Optional hard dollar cap enforced before OpenRouter API calls. |

## Reference Validation & Mutant Generation

```bash
# Generate / verify compile-checked rule-based mutants (AOR, ROR, COR, BOR, CRR, ICR)
python3 scripts/generate_mutants.py                  # held-out golden/mutants/ (§4.1.2 eval)
python3 scripts/generate_mutants.py --pool feedback  # disjoint feedback_mutants/ (E5+ feedback)

# Validate reference testbenches against golden RTL
python3 reference_validation/validate_references.py <design_1> <design_2> ...

# Evaluate all 30 reference testbenches (compile, golden, code/req/functional coverage)
python3 reference_validation/evaluate_references.py
```
