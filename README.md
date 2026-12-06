# chip_design_ai_feedback_research

> **Standardized final evaluation:** The original run results below are retained for provenance. See [final analysis](runs/final_analysis/README.md) for the independently reevaluated and adjudicated results across all 735 trials, including matched-design comparisons and reference-based mutation metrics.

A config-driven experimental framework evaluating how **localized, specification-grounded feedback** (`E1` → `E4`) and **modular per-requirement testbench decomposition** (`R2`) affect the specification fidelity, fault-detection strength, and computational cost of LLM-generated SystemVerilog testbenches across the 30-design **FixMe-30** RTL benchmark suite (`CSCE 689` Tier A Final Project).

---

## Project Docs

| Document | Description |
| :--- | :--- |
| **Phase 2\_3 Research Ideation Report (Proposal)** | [Google Doc](https://docs.google.com/document/d/1e-iE2tZ_PjXUmcsaox_FkN8hZUYj909ze8gNukg219E/edit?tab=t.0#heading=h.zbjs7zyhjnha) — Gap statement, R1–R3 experimental plan (§2.3), and §4.1 evaluation metrics |
| **Phase 2\_2 State-of-the-Art Critique Report** | [Google Doc](https://docs.google.com/document/d/1cQSQqJEJlWYoiBCev0xtpvcPGk5M4IZyx0uO-MyA7vk/edit?tab=t.6xadbu25koxn#heading=h.qom2o355zw38) — Literature critique motivating the feedback comparison gap |
| **Final Experimentation Results (All 28/28 Runs)** | [`docs/experiment_results.md`](docs/experiment_results.md) — Complete §4.1.1–§4.1.7 results across R1, R2, and R3 (4 models), design-by-design matrix, cost/wall-time breakdown, and artifact provenance |
| **Framework Architecture & Contracts** | [`docs/design.md`](docs/design.md) & [`framework/models.py`](framework/models.py) — Pipeline stages (§2.1–§2.3), §4.1 metrics, and full repository layout |
| **Refinement & Regression Mitigation** | [`docs/refinement_strategies.md`](docs/refinement_strategies.md) — Implemented mitigations (modular decomposition, bounded context, reasoning caps) and future work |
| **FixMe-30 Benchmark Audit** | [`docs/fixme30_issues.md`](docs/fixme30_issues.md) — 30-design audit of spec–RTL discrepancies, RTL bugs, and unreachable code/coverpoints (11 clean / 19 audited) |
| **Reference Testbench Validation** | [`reference_validation/README.md`](reference_validation/README.md) — Validation of all 30 `golden/tb/` reference testbenches and 86 rule-based mutants |
| **Experiment Configs Index** | [`configs/experiments/README.md`](configs/experiments/README.md) — Proposal-aligned YAML hierarchy (`r1_single_file/`, `r2_per_requirement/`, `r3_cross_model/`, `profiles/`) |
| **Experiment Runs Index** | [`runs/README.md`](runs/README.md) — Complete index of all 28 committed runs + reference validation |

---

## Experiments

| Experiment | Configs | Runs | Testbenches Generated | Variables |
| :--- | :--- | :--- | :---: | :--- |
| **R1** (§2.3.1) | [`configs/experiments/r1_single_file/`](configs/experiments/r1_single_file/) | [`runs/r1_single_file/`](runs/r1_single_file/) | 4/4 | Monolithic (single-file E1–E4), DeepSeek V4 Flash, FixMe-30 (30 designs), max 5 iterations |
| **R2** (§2.3.2) | [`configs/experiments/r2_per_requirement/`](configs/experiments/r2_per_requirement/) | [`runs/r2_per_requirement/`](runs/r2_per_requirement/) | 3/3 | Modular (per-requirement E2–E4), DeepSeek V4 Flash, FixMe-30 (30 designs), max 3 iterations |
| **R3A** (§2.3.3) | [`configs/experiments/r3_cross_model/r3a_gpt4o_mini/`](configs/experiments/r3_cross_model/r3a_gpt4o_mini/) | [`runs/r3_cross_model/r3a_gpt4o_mini/`](runs/r3_cross_model/r3a_gpt4o_mini/) | 7/7 | Monolithic (E1–E4) + Modular (E2–E4), GPT-4o-mini, FixMe-30 (30 designs) |
| **R3B** (§2.3.3) | [`configs/experiments/r3_cross_model/r3b_deepseek_pro/`](configs/experiments/r3_cross_model/r3b_deepseek_pro/) | [`runs/r3_cross_model/r3b_deepseek_pro/`](runs/r3_cross_model/r3b_deepseek_pro/) | 7/7 | Monolithic (E1–E4) + Modular (E2–E4), DeepSeek V4 Pro (`reasoning.enabled=false`), FixMe-30 (30 designs) |
| **R3C** (§2.3.3) | [`configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/`](configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/) | [`runs/r3_cross_model/r3c_claude_sonnet_5_5/`](runs/r3_cross_model/r3c_claude_sonnet_5_5/) | 7/7 | Monolithic (E1–E4) + Modular (E2–E4), Claude Sonnet 5.5 (`reasoning.effort="low"`), FixMe-15 (15 designs) |
| **Reference Validation** (§4.1.1) | [`reference_validation/`](reference_validation/) | [`runs/reference_validation/`](runs/reference_validation/) | 30/30 | Reference `golden/tb/` suites, FixMe-30 (30 designs), 86 rule-based mutants |

> **Model & budget note:** All runs use `temperature=0` and `seed=0`. Compared to the initial §2.4 model list (`deepseek-v4-flash`, `claude-sonnet-4.5`, `gemini-2.5-pro`), R3 covers four model tiers (`gpt-4o-mini`, `deepseek-v4-flash`, `deepseek-v4-pro`, and `claude-sonnet-5.5`). To stay under a $100 API budget ($90.78 total) and avoid OpenRouter reasoning-token truncation, `deepseek-v4-pro` disables reasoning tokens and `claude-sonnet-5.5` runs on the balanced 15-design subset [`fixme15`](configs/designs/fixme15.yaml) (5 L1, 5 L2, 5 L3; 43 mutants) with `reasoning.effort="low"`.

---

## Key Results

Full 7-metric tables (§4.1.1–§4.1.7) are in [`docs/experiment_results.md`](docs/experiment_results.md). On the apples-to-apples **`fixme15`** slice (`n=15` designs, 43 held-out mutants):

| Feedback Config | GPT-4o-mini (Accept · Mutants) | DeepSeek-v4-flash (Accept · Mutants) | DeepSeek-v4-pro (Accept · Mutants) | Claude Sonnet 5.5 (Accept · Mutants) |
| :--- | :---: | :---: | :---: | :---: |
| **Single-File (E1–E4 range)** | 2–3/15 (13.3–20.0%) · 4–7/43 | 3–5/15 (20.0–33.3%) · 7–10/43 | 1–3/15 (6.7–20.0%) · 3–8/43 | 10–11/15 (66.7–73.3%) · 26–28/43 |
| **E2 Modular** | 11/15 (73.3%) · 10/43 | 13/15 (86.7%) · 26/43 | **15/15 (100.0%)** · 27/43 | 14/15 (93.3%) · **35/43** |
| **E3 Modular** | 12/15 (80.0%) · 11/43 | 13/15 (86.7%) · 27/43 | 13/15 (86.7%) · 19/43 | **15/15 (100.0%) · 37/43** |
| **E4 Modular** | 12/15 (80.0%) · 11/43 | 14/15 (93.3%) · 26/43 | **15/15 (100.0%)** · 29/43 | **15/15 (100.0%) · 37/43** |

- **Modular decomposition dominates across every model tier:** On full `fixme30` (`n=30`, 86 mutants), modular E2–E4 lifts golden acceptance from **16.7%–23.3% → 76.7%–83.3%** on `deepseek-v4-flash` (39/86 mutants), **6.7%–13.3% → 70.0%–80.0%** on `gpt-4o-mini` (12–15/86 mutants), and **3.3%–16.7% → 80.0%–93.3%** on `deepseek-v4-pro` (**44/86 mutants**).
- **Architecture beats raw model scale, and frontier + modular matches the human oracle:** Modular `deepseek-v4-pro` E4 (**15/15**, 29/43 mutants) outperforms monolithic frontier `claude-sonnet-5.5` (**10–11/15**, 26–28/43 mutants), while modular `claude-sonnet-5.5` E3/E4 reaches **15/15 (100.0%) acceptance** and **37/43 (86.0%) mutants killed**.
- **Lower cost per accepted testbench on small/mid tiers:** Modular E4 cuts cost per golden-accepted testbench by **47%** on `deepseek-v4-flash` ($0.0725 → $0.0384), **57%** on `gpt-4o-mini` ($0.1180 → $0.0511), and **47%** on `deepseek-v4-pro` ($0.4557 → $0.2412).

---

## Benchmark Suite (`fixme30` & `fixme15`)

All 30 benchmark designs under `designs/fixme/` (listed in [`configs/designs/fixme30.yaml`](configs/designs/fixme30.yaml): 10 L1, 10 L2, 10 L3; stratified 15-design subset in [`configs/designs/fixme15.yaml`](configs/designs/fixme15.yaml)) include:
- `design.yaml` & `spec.md` — design metadata and unmodified natural-language specification
- `requirements.yaml` — validated requirement groups, requirement-mapped RTL lines, and functional coverpoints
- `golden/rtl/` — unmodified reference Verilog RTL
- `golden/tb/<name>_tb.sv` — validated self-checking reference testbench (30/30 complete)
- `golden/mutants/` — compile-verified rule-based RTL mutants (86 total; 43 on `fixme15`) generated via [`scripts/generate_mutants.py`](scripts/generate_mutants.py)

---

## Quick Start

```bash
pip install -r requirements.txt

# Build the Docker environment (Python 3.12 + iverilog + verilator)
make image

# Validate all design folders and experiment YAML configs
make check

# Print the resolved ExperimentConfig (after multi-parent `extends:` resolution)
make show-config CONFIG=configs/experiments/r2_per_requirement/e4_per_req_fixme30_deepseek.yaml

# Run the full Python unittest suite (93 tests) inside Docker image `spec-fidelity`
make test

# Aggregate a Markdown comparison table across all 28 saved runs under runs/
make report
```

## Running & Resuming Experiments

```bash
# Run an R1 single-file config (E1–E4)
python3 -m framework.control_loop configs/experiments/r1_single_file/e4_functional_coverage_deepseek.yaml

# Run an R2 modular per-requirement config (E2–E4)
python3 -m framework.control_loop configs/experiments/r2_per_requirement/e4_per_req_fixme30_deepseek.yaml

# Run an R3 cross-model config (gpt-4o-mini, deepseek-v4-pro, or claude-sonnet-5.5)
python3 -m framework.control_loop configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e4_per_req_fixme15_claude_sonnet_5_5.yaml

# Resume an interrupted run (add --auto-archive to archive incomplete trials automatically)
python3 -m framework.control_loop --resume configs/experiments/<group>/<config>.yaml runs/<group>/<exp>/<ts>_<sha> --auto-archive

# Re-run only the Section 4.1 final evaluation stage on a saved run
python3 -m framework.control_loop --eval-only runs/<group>/<exp>/<ts>_<sha>
```

## Framework Configuration Flags

All decomposition and operational hardening features are **opt-in** so baseline R1 E1–E4 runs remain strictly reproducible:

| Flag / Setting | Where Configured | Default | Description |
| :--- | :--- | :---: | :--- |
| `per_requirement_files` | `configs/feedback_format/*.yaml` (`FeedbackConfig`) | `false` | Enables R2 modular decomposition: generates isolated `tb_<REQ_ID>.sv` files per requirement group, freezes passing files while iterating only on failing ones, and deterministically stitches them into `final/testbench.sv`. |
| `isolate_cwd` | `configs/simulation/*.yaml` (`SimulationConfig`) | `false` | Runs `vvp` inside each iteration's working directory so `.vcd`/dump files do not pollute the repository root. |
| `--auto-archive` | CLI flag on `--resume` | `false` | Archives incomplete trial directories before re-running them on resume instead of aborting. |
| `LLM_BUDGET_USD` | Environment variable | unset | Optional hard dollar cap enforced before OpenRouter API calls. |
| `LLM_USAGE_LOG` | Environment variable | unset | Optional path to append per-call JSONL token and cost telemetry. |

## Reference Validation & Mutant Generation

```bash
# Generate / verify compile-checked rule-based mutants (AOR, ROR, COR, BOR, CRR, ICR)
python3 scripts/generate_mutants.py

# Validate reference testbenches against golden RTL
python3 reference_validation/validate_references.py <design_1> <design_2> ...

# Evaluate all 30 reference testbenches (compile, golden, code/req/functional coverage)
python3 reference_validation/evaluate_references.py
```
