# chip_design_ai_feedback_research

A config-driven experimental framework evaluating how **localized, specification-grounded feedback** (`E1` → `E4`) and **modular per-requirement testbench decomposition** (`R2`) affect the specification fidelity, fault-detection strength, and computational cost of LLM-generated SystemVerilog testbenches across the 30-design **FixMe-30** RTL benchmark suite (`CSCE 689` Tier A Final Project).

---

## Documentation & Artifact Map

| Document / Artifact | Purpose |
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

## Proposal-to-Repository Alignment (§2.3, §2.4 & §4.1)

All **28/28** proposal-aligned experiments and **30/30** reference validations are complete and committed:

| Proposal Section | Config Folder | Run Folder | Status | Scope |
| :--- | :--- | :--- | :---: | :--- |
| **R1 (§2.3.1)** Base single-file feedback ladder (E1–E4) | [`configs/experiments/r1_single_file/`](configs/experiments/r1_single_file/) | [`runs/r1_single_file/`](runs/r1_single_file/) | **4/4 Done** | `deepseek/deepseek-v4-flash-0731` on `fixme30` (`max_iterations=5`, `temperature=0`, `seed=0`) |
| **R2 (§2.3.2)** Modular per-requirement decomposition (E2–E4) | [`configs/experiments/r2_per_requirement/`](configs/experiments/r2_per_requirement/) | [`runs/r2_per_requirement/`](runs/r2_per_requirement/) | **3/3 Done** | `deepseek/deepseek-v4-flash-0731` with isolated `tb_<REQ_ID>.sv` files on `fixme30` (`max_iterations=3`) |
| **R3 (§2.3.3)** Cross-model comparisons (Single E1–E4 + Modular E2–E4) | [`configs/experiments/r3_cross_model/`](configs/experiments/r3_cross_model/) | [`runs/r3_cross_model/`](runs/r3_cross_model/) | **21/21 Done** | `openai/gpt-4o-mini` (`fixme30`, 7/7), `deepseek/deepseek-v4-pro` (`fixme30`, 7/7), `anthropic/claude-sonnet-5.5` (`fixme15`, 7/7) |
| **§4.1.1** Reference testbench & mutant validation | [`reference_validation/`](reference_validation/) | [`runs/reference_validation/`](runs/reference_validation/) | **30/30 Done** | 30/30 compile & golden pass; 75/86 mutants detected; 96.4% code / 98.8% req / 95.3% func cov |

> **Proposal §2.4 Model & Budget Alignment Note:** While the initial ideation report listed `deepseek-v4-flash`, `claude-sonnet-4.5`, and `gemini-2.5-pro`, the completed R3 matrix evaluates **four distinct capability tiers** (`gpt-4o-mini`, `deepseek-v4-flash`, `deepseek-v4-pro`, and the upgraded frontier `claude-sonnet-5.5`). To stay within our $100 API budget (**$90.78 total spend**) and prevent OpenRouter reasoning-token truncation, `deepseek-v4-pro` ran with `reasoning.enabled=false` and `claude-sonnet-5.5` ran on the balanced 15-design stratified subset [`fixme15`](configs/designs/fixme15.yaml) (5 L1, 5 L2, 5 L3; 43 mutants) with `reasoning.effort="low"`.

---

## Headline Final Results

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
| `per_requirement_files` | `configs/feedback/*.yaml` (`FeedbackConfig`) | `false` | Enables R2 modular decomposition: generates isolated `tb_<REQ_ID>.sv` files per requirement group, freezes passing files while iterating only on failing ones, and deterministically stitches them into `final/testbench.sv`. |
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
