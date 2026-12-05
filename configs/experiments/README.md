# Experiment Configurations

Experiment configs are organized into subfolders by testbench generation strategy and scope:

| Subfolder | Contents | Purpose |
| :--- | :--- | :--- |
| [`single_file/`](single_file/) | `e1_monolithic*` through `e4_functional_coverage*` | Full FixMe-30 **non-per-requirement** (single-file testbench) ladder across E1–E4 (GPT-4o base + DeepSeek V4 Flash). |
| [`per_requirement/`](per_requirement/) | `e2_per_req_fixme30_deepseek.yaml` through `e4_per_req_fixme30_deepseek.yaml` | Full FixMe-30 **per-requirement-group** modular testbench ladder across E2–E4 (`per_requirement_files: true`, `isolate_cwd: true`). |
| [`r3_cross_model/`](r3_cross_model/) | `e1`–`e4` single-file & `e2`–`e4` per-requirement ladders | R3 cross-model evaluations: `openai/gpt-4o-mini` (30 designs), `deepseek/deepseek-v4-pro` (30 designs), and `anthropic/claude-sonnet-5.5` (stratified 15-design subset [`fixme15`](../designs/fixme15.yaml)). |
| [`exploratory_e5/`](exploratory_e5/) | `e5_mutation_feedback*`, `pilot_e5_mutation_feedback_deepseek.yaml` | Optional E5 black-box mutation feedback configs using the disjoint `feedback_mutants/` pool. |
| [`pilots/`](pilots/) | `pilot_e1*` through `pilot_e4*` | 3-design `fixme_pilot` configs (`raminfr`, `uart_rxsm`, `async_fifo`) for fast validation. |
| [`smoke/`](smoke/) | `smoke_e1*`, `smoke_e4_per_req_deepseek.yaml` | 1-design quick smoke tests for CI and local sanity checks. |
| [`profiles/`](profiles/) | `fixme30_per_req_deepseek.yaml` | Shared composable YAML profiles referenced via multi-parent `extends:` (not standalone runnable configs). |

## Quick Examples

```bash
# Single-file E4 on FixMe-30 (DeepSeek V4 Flash)
python3 -m framework.control_loop configs/experiments/single_file/e4_functional_coverage_deepseek.yaml

# Per-requirement-group modular E2–E4 on FixMe-30 (DeepSeek V4 Flash)
python3 -m framework.control_loop configs/experiments/per_requirement/e2_per_req_fixme30_deepseek.yaml
python3 -m framework.control_loop configs/experiments/per_requirement/e3_per_req_fixme30_deepseek.yaml
python3 -m framework.control_loop configs/experiments/per_requirement/e4_per_req_fixme30_deepseek.yaml

# Validate any config and inspect its resolved YAML
make show-config CONFIG=configs/experiments/per_requirement/e4_per_req_fixme30_deepseek.yaml
```
