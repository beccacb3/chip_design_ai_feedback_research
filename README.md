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
- **Proposal-Aligned Runs Index (R1 / R2 / R3):**
  [`runs/README.md`](runs/README.md)

## Proposal-Aligned Experiment Structure (§2.3 & §4.1)

| Proposal Section | Config Folder | Run Folder | Scope |
| :--- | :--- | :--- | :--- |
| **R1 (§2.3.1)** Base single-file feedback ladder (E1–E4) | [`configs/experiments/single_file/`](configs/experiments/single_file/) | [`runs/single_file/`](runs/single_file/) | `deepseek/deepseek-v4-flash-0731` across all 30 `fixme30` designs |
| **R2 (§2.3.2)** Modular per-requirement decomposition (E2–E4) | [`configs/experiments/per_requirement/`](configs/experiments/per_requirement/) | [`runs/per_requirement/`](runs/per_requirement/) | `deepseek/deepseek-v4-flash-0731` with isolated `tb_<REQ_ID>.sv` files across `fixme30` |
| **R3 (§2.3.3)** Cross-model feedback & decomposition comparisons | [`configs/experiments/r3_cross_model/`](configs/experiments/r3_cross_model/) | [`runs/r3_cross_model/`](runs/r3_cross_model/) | `openai/gpt-4o-mini` (`fixme30`), `deepseek/deepseek-v4-pro` (`fixme30`), `anthropic/claude-sonnet-5.5` (`fixme15`) |
| **§4.1.1** Reference testbench validation | [`reference_validation/`](reference_validation/) | [`runs/reference_validation/`](runs/reference_validation/) | Validation of all 30 `golden/tb/` reference testbenches |

## Benchmark Suite (`fixme30`)
All 30 benchmark designs under `designs/fixme/` (listed in [`configs/designs/fixme30.yaml`](configs/designs/fixme30.yaml); 15-design stratified subset in [`configs/designs/fixme15.yaml`](configs/designs/fixme15.yaml)) include:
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
make show-config CONFIG=configs/experiments/per_requirement/e4_per_req_fixme30_deepseek.yaml

# Run the full Python unittest suite inside Docker image `spec-fidelity`
make test

# Aggregate a Markdown comparison table across all saved runs under runs/
make report

# Build the Docker environment (Python + iverilog + verilator)
make image
```

## Running & Resuming Experiments

```bash
# Run an R1 single-file config (E1–E4)
python3 -m framework.control_loop configs/experiments/single_file/e4_functional_coverage_deepseek.yaml

# Run an R2 modular per-requirement config (E2–E4)
python3 -m framework.control_loop configs/experiments/per_requirement/e4_per_req_fixme30_deepseek.yaml

# Run an R3 cross-model config (gpt-4o-mini, deepseek-v4-pro, or claude-sonnet-5.5)
python3 -m framework.control_loop configs/experiments/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5.yaml

# Resume an interrupted run (strict by default; add --auto-archive to archive incomplete trials automatically)
python3 -m framework.control_loop --resume configs/experiments/<group>/<config>.yaml runs/<group>/<exp>/<ts>_<sha> --auto-archive

# Re-run only the Section 4.1 final evaluation stage on a saved run
python3 -m framework.control_loop --eval-only runs/<group>/<exp>/<ts>_<sha>
```

## Framework Configuration Flags

All decomposition and operational hardening features are **opt-in** so baseline R1 E1–E4 runs remain strictly reproducible:

| Flag / Setting | Where Configured | Default | Description |
| :--- | :--- | :---: | :--- |
| `per_requirement_files` | `configs/feedback/*.yaml` (`FeedbackConfig`) | `false` | Enables R2 modular decomposition: generates a standalone `tb_<REQ_ID>.sv` per requirement group, freezes passing files while iterating only on failing ones, and deterministically combines them into a single `final/testbench.sv`. |
| `isolate_cwd` | `configs/simulation/*.yaml` (`SimulationConfig`) | `false` | Runs `vvp` inside the binary's temp/iteration folder so generated `.vcd`/dump artifacts do not clutter the repository root. |
| `--auto-archive` | CLI flag on `--resume` | `false` | Automatically renames and archives incomplete trial folders before re-running them on resume instead of aborting. |
| `LLM_BUDGET_USD` | Environment variable | unset | Optional hard dollar cap enforced before OpenRouter API calls. |

## Reference Validation & Mutant Generation

```bash
# Generate / verify compile-checked rule-based mutants (AOR, ROR, COR, BOR, CRR, ICR)
python3 scripts/generate_mutants.py

# Validate reference testbenches against golden RTL
python3 reference_validation/validate_references.py <design_1> <design_2> ...

# Evaluate all 30 reference testbenches (compile, golden, code/req/functional coverage)
python3 reference_validation/evaluate_references.py
```
