# Experiment Runs Index (Aligned to Research Ideation Report §2.3)

Run directories mirror [`configs/experiments/`](../configs/experiments/). New runs launched via `python3 -m framework.control_loop configs/experiments/<group>/<config>.yaml` automatically save to `runs/<group>/<experiment>/<timestamp>_<git_sha>/`, and `make report` (`python3 -m evaluation.report runs/`) recursively aggregates all subfolders.

### Folder Map
| Subfolder | Maps to Proposal Section | Contents |
| :--- | :--- | :--- |
| [`single_file/`](single_file/) | **R1 (§2.3.1)** | Monolithic single-file E1–E4 runs (`deepseek-v4-flash`, 30 designs) + early GPT-4o 4-design validation |
| [`per_requirement/`](per_requirement/) | **R2 (§2.3.2)** | Modular per-requirement-group E2–E4 runs (`deepseek-v4-flash`, 30 designs) |
| [`r3_cross_model/`](r3_cross_model/) | **R3 (§2.3.3)** | Cross-model E1–E4 R1+R2 runs (`gpt-4o-mini` & `deepseek-v4-pro` on 30 designs; `claude-sonnet-5.5` on 15-design subset `fixme15`) |
| [`pilots/`](pilots/) | Preliminary validation | 3-design `fixme_pilot` and head-to-head A/B modularity runs |
| [`smoke/`](smoke/) | Infrastructure CI | 1-design smoke runs (`counter4`) |
| [`reference_validation/`](reference_validation/) | **§4.1.1 Reference TBs** | Validation of all 30 `golden/tb/` reference testbenches (30/30 pass; 96.4% code / 98.8% req / 95.3% func cov) |

---

## R1 — Base Feedback Experiments (Single-File, `deepseek/deepseek-v4-flash-0731`, 30 Designs)

Proposal §2.3.1: Fixed single-file testbench generation (`max_iterations=5`, `max_repairs=4`, `temperature=0`, `seed=0`) across all 30 `fixme30` designs (10 L1, 10 L2, 10 L3). Only the feedback checks vary from E1 → E4.

| Proposal ID | Feedback Level | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R1E1** | Monolithic (`compile` + `simulate`) | [`e1_monolithic_deepseek.yaml`](../configs/experiments/single_file/e1_monolithic_deepseek.yaml) | [`single_file/e1_monolithic_deepseek/2026-12-01_052711_6028ece`](single_file/e1_monolithic_deepseek/2026-12-01_052711_6028ece/) | Done | 27/30 (90%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 10/86 (100.0%) | 100.0% / 100.0% / 96.8% | $0.31 ($0.0615) |
| **R1E2** | + Requirement groups | [`e2_requirement_groups_deepseek.yaml`](../configs/experiments/single_file/e2_requirement_groups_deepseek.yaml) | [`single_file/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece`](single_file/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece/) | Done | 28/30 (93%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 10/86 (100.0%) | 100.0% / 100.0% / 98.6% | $0.37 ($0.0744) |
| **R1E3** | + Req. code coverage | [`e3_req_code_coverage_deepseek.yaml`](../configs/experiments/single_file/e3_req_code_coverage_deepseek.yaml) | [`single_file/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece`](single_file/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece/) | Done | 27/30 (90%) | **7/30 (23.3%)** (6/10, 1/10, 0/10) | 13/86 (100.0%) | 100.0% / 100.0% / 95.8% | $0.39 ($0.0553) |
| **R1E4** | + Functional coverage | [`e4_functional_coverage_deepseek.yaml`](../configs/experiments/single_file/e4_functional_coverage_deepseek.yaml) | [`single_file/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece`](single_file/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece/) | Done | 28/30 (93%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 9/86 (86.7%) | 100.0% / 100.0% / 100.0% | $0.36 ($0.0725) |

---

## R2 — Modular Per-Requirement Decomposition (`deepseek/deepseek-v4-flash-0731`, 30 Designs)

Proposal §2.3.2: Extends R1 by generating isolated `tb_<REQ_ID>.sv` files per requirement group (`per_requirement_files=true`, `isolate_cwd=true`, `max_iterations=3`, `max_repairs=max(4, 2X)`), freezing passing files and combining into `final/testbench.sv`. E1 is excluded since it has no requirement-group decomposition.

| Proposal ID | Feedback Level | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R2E2** | Per-req + Requirement groups | [`e2_per_req_fixme30_deepseek.yaml`](../configs/experiments/per_requirement/e2_per_req_fixme30_deepseek.yaml) | [`per_requirement/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708`](per_requirement/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/) | Done (PR #11) | 30/30 (100%) | **23/30 (76.7%)** (9/10, 6/10, 8/10) | 39/86 (65.8%) | 87.5% / 93.5% / 77.4% | $1.08 ($0.0471) |
| **R2E3** | Per-req + Req. code coverage | [`e3_per_req_fixme30_deepseek.yaml`](../configs/experiments/per_requirement/e3_per_req_fixme30_deepseek.yaml) | [`per_requirement/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708`](per_requirement/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/) | Done (PR #11) | 30/30 (100%) | **25/30 (83.3%)** (10/10, 7/10, 8/10) | 39/86 (59.4%) | 84.2% / 90.7% / 74.1% | $1.09 ($0.0435) |
| **R2E4** | Per-req + Functional coverage | [`e4_per_req_fixme30_deepseek.yaml`](../configs/experiments/per_requirement/e4_per_req_fixme30_deepseek.yaml) | [`per_requirement/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14`](per_requirement/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/) | Done (`main`) | 30/30 (100%) | **25/30 (83.3%)** (10/10, 7/10, 8/10) | 39/86 (60.6%) | 84.7% / 92.1% / 74.8% | $0.96 ($0.0384) |

---

## R3 — Cross-Model Comparisons (`runs/r3_cross_model/`)

Proposal §2.3.3: Repeats the R1 (single-file E1–E4) and R2 (modular E2–E4) experiments across additional model capability tiers: **`openai/gpt-4o-mini`** (all 30 designs), **`deepseek/deepseek-v4-pro`** (all 30 designs), and **`anthropic/claude-sonnet-5.5`** (stratified 15-design subset [`fixme15`](../configs/designs/fixme15.yaml): 5 L1, 5 L2, 5 L3).

### R3A — `openai/gpt-4o-mini` (All 30 Designs, `fixme30`)

| Proposal ID | Mode & Feedback | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R3-R1E1** | Single-file E1 | [`e1_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e1_single_fixme30_gpt4o_mini.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E2** | Single-file E2 | [`e2_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e2_single_fixme30_gpt4o_mini.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E3** | Single-file E3 | [`e3_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e3_single_fixme30_gpt4o_mini.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E4** | Single-file E4 | [`e4_single_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e4_single_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2`](r3_cross_model/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2/) | Done | 21/30 (70%) | **3/30 (10.0%)** (3/10, 0/10, 0/10) | 7/86 (88.9%) | 100.0% / 100.0% / 100.0% | $0.35 ($0.1180) |
| **R3-R2E2** | Modular per-req E2 | [`e2_per_req_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e2_per_req_fixme30_gpt4o_mini.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E3** | Modular per-req E3 | [`e3_per_req_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e3_per_req_fixme30_gpt4o_mini.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E4** | Modular per-req E4 | [`e4_per_req_fixme30_gpt4o_mini.yaml`](../configs/experiments/r3_cross_model/e4_per_req_fixme30_gpt4o_mini.yaml) | [`r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2`](r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/) | In Progress (27/30) | 27/27 (100%) | **21/27 (77.8%)** (9/10, 7/10, 5/7) | 12/86 (22.5%) | 72.4% / 74.6% / 52.7% | $0.97 ($0.0461) |

### R3B — `deepseek/deepseek-v4-pro` (All 30 Designs, `fixme30`)

| Proposal ID | Mode & Feedback | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R3-R1E1** | Single-file E1 | [`e1_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e1_single_fixme30_deepseek_pro.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E2** | Single-file E2 | [`e2_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e2_single_fixme30_deepseek_pro.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E3** | Single-file E3 | [`e3_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e3_single_fixme30_deepseek_pro.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E4** | Single-file E4 | [`e4_single_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e4_single_fixme30_deepseek_pro.yaml) | [`r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_060604_e794d2a2`](r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_060604_e794d2a2/) | In Progress (3/30) | 3/3 (100%) | **3/3 (100.0%)** (3/3, 0/0, 0/0) | 6/86 (100.0%) | 100.0% / 100.0% / 100.0% | $0.08 ($0.0272) |
| **R3-R2E2** | Modular per-req E2 | [`e2_per_req_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e2_per_req_fixme30_deepseek_pro.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E3** | Modular per-req E3 | [`e3_per_req_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e3_per_req_fixme30_deepseek_pro.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E4** | Modular per-req E4 | [`e4_per_req_fixme30_deepseek_pro.yaml`](../configs/experiments/r3_cross_model/e4_per_req_fixme30_deepseek_pro.yaml) | [`r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_062341_e794d2a2`](r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_062341_e794d2a2/) | In Progress (10/30) | 10/10 (100%) | **10/10 (100.0%)** (10/10, 0/0, 0/0) | 21/86 (85.2%) | 98.6% / 99.0% / 96.6% | $1.55 ($0.1552) |

### R3C — `anthropic/claude-sonnet-5.5` (Stratified 15-Design Subset, [`fixme15`](../configs/designs/fixme15.yaml))

To stay within budget while evaluating the full E1–E4 single-file and E2–E4 modular ladder on a frontier model, Claude Sonnet 5.5 runs on a balanced **15-design subset (`fixme15`: 5 L1, 5 L2, 5 L3)** rather than all 30 designs (apples-to-apples comparisons against DeepSeek and GPT-4o-mini slice their 30-design runs to these exact 15 designs).

| Proposal ID | Mode & Feedback | Config | Job Run Directory | Status | Compile | Golden RTL Accept (L1, L2, L3) | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Cost (Cost/Accept) |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **R3-R1E1** | Single-file E1 (15 designs) | [`e1_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e1_single_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E2** | Single-file E2 (15 designs) | [`e2_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e2_single_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E3** | Single-file E3 (15 designs) | [`e3_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e3_single_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R1E4** | Single-file E4 (15 designs) | [`e4_single_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e4_single_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E2** | Modular per-req E2 (15 designs) | [`e2_per_req_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E3** | Modular per-req E3 (15 designs) | [`e3_per_req_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |
| **R3-R2E4** | Modular per-req E4 (15 designs) | [`e4_per_req_fixme15_claude_sonnet_5_5.yaml`](../configs/experiments/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5.yaml) | *(pending)* | Configured (pending) | — | — | — | — | — |

#### Designs Included in `fixme15` (5 L1, 5 L2, 5 L3 — 7 Clean, 8 Audited Spec–RTL Issue Designs)

| Tier | Designs Included (5 per Tier) | Clean / Audited Split |
| :---: | :--- | :---: |
| **L1** | `dffr_async`, `dp_mux2es`, `alu_select`, `crc_7`, `ziptimer` | 3 clean / 2 audited |
| **L2** | `idex_stage`, `fpu_sub`, `wishbonearb`, `generic_fifo_ctrl`, `uart_rxsm` | 2 clean / 3 audited |
| **L3** | `omsp_register_file`, `bresenham_line`, `ima_adpcm_dec`, `mdio_slave`, `async_fifo` | 2 clean / 3 audited |

---

## Supporting Validation, Pilot & Early Runs

| Run | Folder | Scope / Purpose | Summary |
| :--- | :--- | :--- | :--- |
| **Reference Validation** | [`reference_validation/20261201_041002_689861`](reference_validation/20261201_041002_689861/) | All 30 `golden/tb/` reference testbenches | 30/30 compile & golden pass; 96.4% code / 98.8% req / 95.3% func cov |
| **A/B Clean-3 Baseline vs. Modular** | [`pilots/ab_clean3_e4_baseline_deepseek/`](pilots/ab_clean3_e4_baseline_deepseek/), [`pilots/ab_clean3_e4_per_req_deepseek/`](pilots/ab_clean3_e4_per_req_deepseek/) | 3-design head-to-head E4 modularity check | Single-file 1/3 (33.3%) → Modular 2/3 (66.7%) |
| **3-Design Pilot (E4)** | [`pilots/pilot_e4_functional_coverage_deepseek/`](pilots/pilot_e4_functional_coverage_deepseek/), [`pilots/ab_pilot_e4_per_req_deepseek/`](pilots/ab_pilot_e4_per_req_deepseek/) | `fixme_pilot` (`raminfr`, `uart_rxsm`, `async_fifo`) | 1/3 golden accept (`raminfr` 100% mutation/cov) |
| **Smoke Test (Modular E4)** | [`smoke/smoke_e4_per_req_deepseek/`](smoke/smoke_e4_per_req_deepseek/) | 1-design `counter4` sanity check | 1/1 compile & golden pass, 100% mutation/cov ($0.003) |
| **Early GPT-4o Validation** | [`single_file/e1_monolithic/`](single_file/e1_monolithic/), [`single_file/e4_functional_coverage/`](single_file/e4_functional_coverage/) | Nov 22 initial 4-design pipeline check (`gpt-4o`) | E1: 3/4 (75%) accept; E4: 4/4 (100%) accept |
