# Experiment Runs Index (Aligned to Research Ideation Report §2.3 — All 28/28 Runs Complete)

> **Final analysis:** [final_analysis/](final_analysis/README.md) contains the standardized evaluation summaries and adjudicated trial-level results for all 735 saved testbenches. The original run directories and results below are unchanged.

Run directories mirror [`configs/experiments/`](../configs/experiments/). All **28/28** proposal-aligned experiments (4 R1 + 3 R2 + 21 R3) plus the 30-design reference validation are complete and committed. New runs launched via `python3 -m framework.control_loop configs/experiments/<group>/<config>.yaml` automatically save to `runs/<group>/<experiment>/<timestamp>_<git_sha>/`, and `make report` (`python3 -m evaluation.report runs/`) recursively aggregates all subfolders.

### Folder Map
| Subfolder | Maps to Proposal Section | Contents |
| :--- | :--- | :--- |
| [`r1_single_file/`](r1_single_file/) | **R1 (§2.3.1)** | Monolithic single-file E1–E4 runs (`deepseek-v4-flash`, 30 designs) |
| [`r2_per_requirement/`](r2_per_requirement/) | **R2 (§2.3.2)** | Modular per-requirement-group E2–E4 runs (`deepseek-v4-flash`, 30 designs) |
| [`r3_cross_model/r3a_gpt4o_mini/`](r3_cross_model/r3a_gpt4o_mini/) | **R3A (§2.3.3)** | Cross-model E1–E4 single-file + E2–E4 modular runs (`openai/gpt-4o-mini`, `fixme30`, 7/7 done) |
| [`r3_cross_model/r3b_deepseek_pro/`](r3_cross_model/r3b_deepseek_pro/) | **R3B (§2.3.3)** | Cross-model E1–E4 single-file + E2–E4 modular runs (`deepseek/deepseek-v4-pro`, `fixme30`, 7/7 done) |
| [`r3_cross_model/r3c_claude_sonnet_5_5/`](r3_cross_model/r3c_claude_sonnet_5_5/) | **R3C (§2.3.3)** | Cross-model E1–E4 single-file + E2–E4 modular runs (`anthropic/claude-sonnet-5.5`, `fixme15`, 7/7 done) |
| [`reference_validation/`](reference_validation/) | **§4.1.1 Reference TBs** | Validation of all 30 `golden/tb/` reference testbenches (30/30 pass; 96.4% code / 98.8% req / 95.3% func cov) |

---

## R1 — Base Feedback Experiments (Single-File, `deepseek/deepseek-v4-flash-0731`, 30 Designs)

Proposal §2.3.1: Fixed single-file testbench generation (`max_iterations=5`, `max_repairs=4`, `temperature=0`, `seed=0`) across all 30 `fixme30` designs (10 L1, 10 L2, 10 L3). Only the feedback checks vary from E1 → E4.

| Proposal ID | Feedback Level | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R1E1** | Monolithic (`compile` + `simulate`) | [`e1_monolithic_deepseek.yaml`](../configs/experiments/r1_single_file/e1_monolithic_deepseek.yaml) | [`r1_single_file/e1_monolithic_deepseek/2026-12-01_052711_6028ece`](r1_single_file/e1_monolithic_deepseek/2026-12-01_052711_6028ece/) | Done | 27/30 (90%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 10/86 (100.0%) | 100.0% / 100.0% / 96.8% | $0.31 ($0.0615) |
| **R1E2** | + Requirement groups | [`e2_requirement_groups_deepseek.yaml`](../configs/experiments/r1_single_file/e2_requirement_groups_deepseek.yaml) | [`r1_single_file/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece`](r1_single_file/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece/) | Done | 28/30 (93%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 10/86 (100.0%) | 100.0% / 100.0% / 98.6% | $0.37 ($0.0744) |
| **R1E3** | + Req. code coverage | [`e3_req_code_coverage_deepseek.yaml`](../configs/experiments/r1_single_file/e3_req_code_coverage_deepseek.yaml) | [`r1_single_file/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece`](r1_single_file/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece/) | Done | 27/30 (90%) | **7/30 (23.3%)** (6/10, 1/10, 0/10) | 13/86 (100.0%) | 100.0% / 100.0% / 95.8% | $0.39 ($0.0553) |
| **R1E4** | + Functional coverage | [`e4_functional_coverage_deepseek.yaml`](../configs/experiments/r1_single_file/e4_functional_coverage_deepseek.yaml) | [`r1_single_file/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece`](r1_single_file/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece/) | Done | 28/30 (93%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 9/86 (86.7%) | 100.0% / 100.0% / 100.0% | $0.36 ($0.0725) |

---

## R2 — Modular Per-Requirement Decomposition (`deepseek/deepseek-v4-flash-0731`, 30 Designs)

Proposal §2.3.2: Extends R1 by generating isolated `tb_<REQ_ID>.sv` files per requirement group (`per_requirement_files=true`, `isolate_cwd=true`, `max_iterations=3`, `max_repairs=max(4, 2X)`), freezing passing files and combining into `final/testbench.sv`. E1 is excluded since it has no requirement-group decomposition.

| Proposal ID | Feedback Level | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R2E2** | Per-req + Requirement groups | [`e2_per_req_fixme30_deepseek.yaml`](../configs/experiments/r2_per_requirement/e2_per_req_fixme30_deepseek.yaml) | [`r2_per_requirement/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708`](r2_per_requirement/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/) | Done | 30/30 (100%) | **23/30 (76.7%)** (9/10, 6/10, 8/10) | 39/86 (65.8%) | 87.5% / 93.5% / 77.4% | $1.08 ($0.0471) |
| **R2E3** | Per-req + Req. code coverage | [`e3_per_req_fixme30_deepseek.yaml`](../configs/experiments/r2_per_requirement/e3_per_req_fixme30_deepseek.yaml) | [`r2_per_requirement/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708`](r2_per_requirement/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/) | Done | 30/30 (100%) | **25/30 (83.3%)** (10/10, 7/10, 8/10) | 39/86 (59.4%) | 84.2% / 90.7% / 74.1% | $1.09 ($0.0435) |
| **R2E4** | Per-req + Functional coverage | [`e4_per_req_fixme30_deepseek.yaml`](../configs/experiments/r2_per_requirement/e4_per_req_fixme30_deepseek.yaml) | [`r2_per_requirement/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14`](r2_per_requirement/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/) | Done | 30/30 (100%) | **25/30 (83.3%)** (10/10, 7/10, 8/10) | 39/86 (60.6%) | 84.7% / 92.1% / 74.8% | $0.96 ($0.0384) |

---

## R3 — Cross-Model Comparisons (`runs/r3_cross_model/`)

Proposal §2.3.3: Repeats the R1 (single-file E1–E4) and R2 (modular E2–E4) experiments across additional model capability tiers: **`openai/gpt-4o-mini`** (all 30 designs), **`deepseek/deepseek-v4-pro`** (all 30 designs, `reasoning.enabled=false`), and **`anthropic/claude-sonnet-5.5`** (stratified 15-design subset [`fixme15`](../configs/designs/fixme15.yaml): 5 L1, 5 L2, 5 L3, `reasoning.effort="low"`).

### R3A — `openai/gpt-4o-mini` (All 30 Designs, `fixme30`)

| Proposal ID | Mode & Feedback | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R3-R1E1** | Single-file E1 | [`e1_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e1_single_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e1_single_fixme30_gpt4o_mini/2026-12-05_180039_14ed713b`](r3_cross_model/r3a_gpt4o_mini/e1_single_fixme30_gpt4o_mini/2026-12-05_180039_14ed713b/) | Done | 25/30 (83%) | **4/30 (13.3%)** (4/10, 0/10, 0/10) | 6/86 (66.7%) | 87.5% / 87.5% / 67.8% | $0.25 ($0.0632) |
| **R3-R1E2** | Single-file E2 | [`e2_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e2_single_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e2_single_fixme30_gpt4o_mini/2026-12-05_184429_14ed713b`](r3_cross_model/r3a_gpt4o_mini/e2_single_fixme30_gpt4o_mini/2026-12-05_184429_14ed713b/) | Done | 23/30 (77%) | **2/30 (6.7%)** (2/10, 0/10, 0/10) | 4/86 (75.0%) | 100.0% / 100.0% / 93.5% | $0.35 ($0.1761) |
| **R3-R1E3** | Single-file E3 | [`e3_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e3_single_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e3_single_fixme30_gpt4o_mini/2026-12-05_194414_14ed713b`](r3_cross_model/r3a_gpt4o_mini/e3_single_fixme30_gpt4o_mini/2026-12-05_194414_14ed713b/) | Done | 21/30 (70%) | **2/30 (6.7%)** (2/10, 0/10, 0/10) | 4/86 (75.0%) | 100.0% / 100.0% / 96.7% | $0.37 ($0.1825) |
| **R3-R1E4** | Single-file E4 | [`e4_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e4_single_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2`](r3_cross_model/r3a_gpt4o_mini/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/) | Done | 21/30 (70%) | **3/30 (10.0%)** (3/10, 0/10, 0/10) | 7/86 (88.9%) | 100.0% / 100.0% / 100.0% | $0.35 ($0.1180) |
| **R3-R2E2** | Modular per-req E2 | [`e2_per_req_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e2_per_req_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b`](r3_cross_model/r3a_gpt4o_mini/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/) | Done | 30/30 (100%) | **21/30 (70.0%)** (9/10, 5/10, 7/10) | 15/86 (25.8%) | 69.8% / 70.8% / 43.7% | $1.18 ($0.0563) |
| **R3-R2E3** | Modular per-req E3 | [`e3_per_req_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e3_per_req_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b`](r3_cross_model/r3a_gpt4o_mini/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/) | Done | 30/30 (100%) | **22/30 (73.3%)** (8/10, 6/10, 8/10) | 15/86 (25.4%) | 71.0% / 74.6% / 48.3% | $1.19 ($0.0539) |
| **R3-R2E4** | Modular per-req E4 | [`e4_per_req_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/r3a_gpt4o_mini/e4_per_req_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/r3a_gpt4o_mini/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2`](r3_cross_model/r3a_gpt4o_mini/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/) | Done | 30/30 (100%) | **24/30 (80.0%)** (9/10, 7/10, 8/10) | 12/86 (19.6%) | 67.9% / 71.3% / 46.8% | $1.23 ($0.0511) |

### R3B — `deepseek/deepseek-v4-pro` (All 30 Designs, `fixme30`)

| Proposal ID | Mode & Feedback | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R3-R1E1** | Single-file E1 | [`e1_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e1_single_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/) | Done | 26/30 (87%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 11/86 (100.0%) | 100.0% / 100.0% / 98.8% | $1.79 ($0.3580) |
| **R3-R1E2** | Single-file E2 | [`e2_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e2_single_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/) | Done | 24/30 (80%) | **5/30 (16.7%)** (4/10, 1/10, 0/10) | 11/86 (100.0%) | 100.0% / 100.0% / 100.0% | $2.57 ($0.5130) |
| **R3-R1E3** | Single-file E3 | [`e3_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e3_single_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/) | Done | 23/30 (77%) | **1/30 (3.3%)** (1/10, 0/10, 0/10) | 3/86 (100.0%) | 100.0% / 100.0% / 100.0% | $2.50 ($2.4969) |
| **R3-R1E4** | Single-file E4 | [`e4_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e4_single_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/) | Done | 29/30 (97%) | **4/30 (13.3%)** (3/10, 1/10, 0/10) | 8/86 (83.3%) | 100.0% / 100.0% / 100.0% | $1.82 ($0.4557) |
| **R3-R2E2** | Modular per-req E2 | [`e2_per_req_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e2_per_req_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/) | Done | 30/30 (100%) | **28/30 (93.3%)** (10/10, 10/10, 8/10) | 44/86 (62.3%) | 86.8% / 90.3% / 72.8% | $6.37 ($0.2276) |
| **R3-R2E3** | Modular per-req E3 | [`e3_per_req_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e3_per_req_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/) | Done | 30/30 (100%) | **24/30 (80.0%)** (10/10, 6/10, 8/10) | 35/86 (58.7%) | 86.1% / 91.7% / 74.9% | $6.90 ($0.2876) |
| **R3-R2E4** | Modular per-req E4 | [`e4_per_req_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/r3b_deepseek_pro/e4_per_req_fixme30_deepseek_pro.yaml) | [`r3_cross_model/r3b_deepseek_pro/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef`](r3_cross_model/r3b_deepseek_pro/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/) | Done | 30/30 (100%) | **27/30 (90.0%)** (9/10, 10/10, 8/10) | 44/86 (60.0%) | 87.9% / 91.8% / 77.4% | $6.51 ($0.2412) |

### R3C — `anthropic/claude-sonnet-5.5` (Stratified 15-Design Subset, [`fixme15`](../configs/designs/fixme15.yaml))

To stay within budget while evaluating the full E1–E4 single-file and E2–E4 modular ladder on a frontier model, Claude Sonnet 5.5 runs on a balanced **15-design subset (`fixme15`: 5 L1, 5 L2, 5 L3; 43 held-out mutants)** rather than all 30 designs (apples-to-apples comparisons against DeepSeek and GPT-4o-mini slice their 30-design runs to these exact 15 designs).

| Proposal ID | Mode & Feedback | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R3-R1E1** | Single-file E1 (15 designs) | [`e1_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e1_single_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e1_single_fixme15_claude_sonnet_5_5/2026-12-05_190355_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e1_single_fixme15_claude_sonnet_5_5/2026-12-05_190355_eeb0ceef/) | Done | 15/15 (100%) | **11/15 (73.3%)** (5/5, 3/5, 3/5) | 26/43 (92.6%) | 99.7% / 100.0% / 94.1% | $2.42 ($0.2196) |
| **R3-R1E2** | Single-file E2 (15 designs) | [`e2_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e2_single_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e2_single_fixme15_claude_sonnet_5_5/2026-12-05_191959_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e2_single_fixme15_claude_sonnet_5_5/2026-12-05_191959_eeb0ceef/) | Done | 15/15 (100%) | **10/15 (66.7%)** (5/5, 3/5, 2/5) | 27/43 (96.7%) | 100.0% / 100.0% / 98.6% | $3.75 ($0.3747) |
| **R3-R1E3** | Single-file E3 (15 designs) | [`e3_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e3_single_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e3_single_fixme15_claude_sonnet_5_5/2026-12-05_194340_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e3_single_fixme15_claude_sonnet_5_5/2026-12-05_194340_eeb0ceef/) | Done | 15/15 (100%) | **11/15 (73.3%)** (5/5, 4/5, 2/5) | 28/43 (90.9%) | 99.9% / 100.0% / 99.4% | $3.36 ($0.3058) |
| **R3-R1E4** | Single-file E4 (15 designs) | [`e4_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e4_single_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e4_single_fixme15_claude_sonnet_5_5/2026-12-05_200528_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e4_single_fixme15_claude_sonnet_5_5/2026-12-05_200528_eeb0ceef/) | Done | 14/15 (93%) | **10/15 (66.7%)** (5/5, 3/5, 2/5) | 27/43 (96.7%) | 100.0% / 100.0% / 100.0% | $3.38 ($0.3384) |
| **R3-R2E2** | Modular per-req E2 (15 designs) | [`e2_per_req_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e2_per_req_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/) | Done | 15/15 (100%) | **14/15 (93.3%)** (4/5, 5/5, 5/5) | 35/43 (85.7%) | 98.7% / 99.1% / 96.8% | $9.03 ($0.6452) |
| **R3-R2E3** | Modular per-req E3 (15 designs) | [`e3_per_req_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e3_per_req_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/) | Done | 15/15 (100%) | **15/15 (100.0%)** (5/5, 5/5, 5/5) | 37/43 (90.5%) | 96.8% / 99.2% / 97.6% | $9.63 ($0.6417) |
| **R3-R2E4** | Modular per-req E4 (15 designs) | [`e4_per_req_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/r3c_claude_sonnet_5_5/e4_per_req_fixme15_claude_sonnet_5_5.yaml) | [`r3_cross_model/r3c_claude_sonnet_5_5/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef`](r3_cross_model/r3c_claude_sonnet_5_5/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/) | Done | 15/15 (100%) | **15/15 (100.0%)** (5/5, 5/5, 5/5) | 37/43 (86.7%) | 96.6% / 99.2% / 96.9% | $9.91 ($0.6609) |

#### Designs Included in `fixme15` (5 L1, 5 L2, 5 L3 — 7 Clean, 8 Audited Spec–RTL Issue Designs)

| Tier | Designs Included (5 per Tier) | Clean / Audited Split |
| :---: | :--- | :---: |
| **L1** | `dffr_async`, `dp_mux2es`, `alu_select`, `crc_7`, `ziptimer` | 3 clean / 2 audited |
| **L2** | `idex_stage`, `fpu_sub`, `wishbonearb`, `generic_fifo_ctrl`, `uart_rxsm` | 2 clean / 3 audited |
| **L3** | `omsp_register_file`, `bresenham_line`, `ima_adpcm_dec`, `mdio_slave`, `async_fifo` | 2 clean / 3 audited |

---

## §4.1.1 Reference Validation

| Run | Folder | Scope / Purpose | Summary |
| :--- | :--- | :--- | :--- |
| **Reference Validation** | [`reference_validation/20261201_041002_689861`](reference_validation/20261201_041002_689861/) | All 30 `golden/tb/` reference testbenches | 30/30 compile & golden pass; 75/86 mutants killed; 96.4% code / 98.8% req / 95.3% func cov |
