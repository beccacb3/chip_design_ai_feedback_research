# Experiment Configurations (Aligned to Proposal §2.3)

Experiment configs are organized into subfolders mirroring the Research Ideation Report (§2.3) and [`runs/`](../../runs/README.md):

| Subfolder | Proposal Section | Contents |
| :--- | :---: | :--- |
| [`r1_single_file/`](r1_single_file/) | **R1 (§2.3.1)** | Base single-file E1–E4 feedback ladder (`e1_monolithic*`–`e4_functional_coverage*`; base templates + DeepSeek V4 Flash on `fixme30`). |
| [`r2_per_requirement/`](r2_per_requirement/) | **R2 (§2.3.2)** | Modular per-requirement-group E2–E4 ladder (`e2_per_req*`–`e4_per_req*` on DeepSeek V4 Flash, `fixme30`). |
| [`r3_cross_model/r3a_gpt4o_mini/`](r3_cross_model/r3a_gpt4o_mini/) | **R3A (§2.3.3)** | Cross-model E1–E4 single-file & E2–E4 modular configs for `openai/gpt-4o-mini` (`fixme30`, 7 configs). |
| [`r3_cross_model/r3b_deepseek_pro/`](r3_cross_model/r3b_deepseek_pro/) | **R3B (§2.3.3)** | Cross-model E1–E4 single-file & E2–E4 modular configs for `deepseek/deepseek-v4-pro` (`fixme30`, 7 configs). |
| [`r3_cross_model/r3c_claude_sonnet_5_5/`](r3_cross_model/r3c_claude_sonnet_5_5/) | **R3C (§2.3.3)** | Cross-model E1–E4 single-file & E2–E4 modular configs for `anthropic/claude-sonnet-5.5` ([`fixme15`](../designs/fixme15.yaml), 7 configs). |
| [`profiles/`](profiles/) | Shared templates | Composable per-requirement profiles (`fixme30_per_req_deepseek.yaml`, `fixme30_per_req_gpt4o_mini.yaml`, `fixme30_per_req_deepseek_pro.yaml`, `fixme15_per_req_claude_sonnet_5_5.yaml`) referenced via multi-parent `extends:`. |

### Smoke Test Config
- [`smoke/`](smoke/): Single-design smoke config (`smoke_e1_deepseek.yaml` on `dffr_async`) for quick manual verification. Unit-test-only configs and dummy designs live under [`tests/smoke/`](../../tests/smoke/).

### How Feedback Escalation (E1 → E4) Is Configured
- **`configs/in_loop_checks/`** defines the individual checks that escalate across **E1 → E4** (`compile`, `simulate`, `requirement_groups`, `req_code_coverage`, `req_functional_coverage`). Each experiment YAML in `r1_single_file/` extends the previous level and adds the next check to its `testing:` list.
- **`configs/feedback_format/`** controls *how* the prompt and testbench are structured (`monolithic.yaml` for E1, `requirement_groups.yaml` shared by single-file E2–E4, and `per_requirement_files.yaml` shared by modular E2–E4).

## Quick Examples

```bash
# Single-file E4 on FixMe-30 (DeepSeek V4 Flash)
python3 -m framework.control_loop configs/experiments/r1_single_file/e4_functional_coverage_deepseek.yaml

# Per-requirement-group modular E2–E4 on FixMe-30 (DeepSeek V4 Flash)
python3 -m framework.control_loop configs/experiments/r2_per_requirement/e2_per_req_fixme30_deepseek.yaml
python3 -m framework.control_loop configs/experiments/r2_per_requirement/e3_per_req_fixme30_deepseek.yaml
python3 -m framework.control_loop configs/experiments/r2_per_requirement/e4_per_req_fixme30_deepseek.yaml

# Validate any config and inspect its resolved YAML
make show-config CONFIG=configs/experiments/r2_per_requirement/e4_per_req_fixme30_deepseek.yaml
```
