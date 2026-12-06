# FixMe-30 Experimentation Results (All 28/28 Runs Complete)

> **Evaluation version:** This document preserves the original experiment evaluation results. See the [standardized final analysis](../runs/final_analysis/README.md) for the independently reevaluated and adjudicated results. Some compilation, golden acceptance, and mutation outcomes differ under the standardized evaluator. Use consistent evaluation versions and mutation denominators when reporting results.

Consolidated experimental results aligned to the Research Ideation Report (§2.3 & §4.1.1–§4.1.7) across the 30-design [`fixme30`](../configs/designs/fixme30.yaml) benchmark suite (10 Level 1, 10 Level 2, 10 Level 3; 86 held-out mutants) and the stratified 15-design subset [`fixme15`](../configs/designs/fixme15.yaml) (5 L1, 5 L2, 5 L3; 43 held-out mutants): **R1** single-file feedback (**E1–E4**), **R2** modular per-requirement decomposition (**Modular E2–E4**), and **R3** cross-model comparisons across four model tiers (`openai/gpt-4o-mini`, `deepseek/deepseek-v4-flash-0731`, `deepseek/deepseek-v4-pro`, and `anthropic/claude-sonnet-5.5`).

> **Reproducibility & Proposal §2.4 Alignment:** All 28 experiments ran via OpenRouter at `temperature=0` with `seed=0` (`max_iterations=5` single-file, `3` modular) against unmodified `spec.md` and `golden/rtl/` files, evaluated on held-out rule-based RTL mutants (`golden/mutants/`). Reasoning tokens were disabled for DeepSeek models (`reasoning.enabled=false`) and capped at `reasoning.effort="low"` for `anthropic/claude-sonnet-5.5` (OpenRouter mandatory-reasoning endpoint) to prevent `max_tokens=16384` truncation stalls and stay within our $100 API budget (**$90.78 total spend** across all runs). For spec–RTL discrepancies affecting golden acceptance, see [`docs/fixme30_issues.md`](fixme30_issues.md).

## Key Takeaways

- **Single-file E1–E4 plateau early across non-frontier models:** On `deepseek-v4-flash`, compilation succeeds on 90.0%–93.3% of designs, yet golden RTL acceptance stays at **16.7%–23.3%** (5/30 to 7/30), with **0/10 on Level 3** across `deepseek-v4-flash`, `gpt-4o-mini`, and `deepseek-v4-pro`.
- **Per-requirement modularity delivers a massive jump across every model tier:** Modular E2–E4 reaches **100% compilation** and lifts golden acceptance to **76.7%–83.3%** (`deepseek-v4-flash`, 39/86 mutants), **70.0%–80.0%** (`gpt-4o-mini`, 12–15/86 mutants), **80.0%–93.3%** (`deepseek-v4-pro`, **44/86 mutants**), and **93.3%–100.0%** (`claude-sonnet-5.5` on `fixme15`, **37/43 = 86.0% mutants**).
- **Architecture beats raw model scale:** On `fixme15`, modular `deepseek-v4-pro` E4 (**15/15 = 100.0%**, 29/43 mutants) outperforms monolithic frontier `claude-sonnet-5.5` (**10–11/15 = 66.7–73.3%**, 26–28/43 mutants); even budget `deepseek-v4-flash` Modular E4 (**14/15 = 93.3%**, 26/43 mutants) beats monolithic Sonnet on acceptance at a fraction of the cost.
- **Golden acceptance alone is insufficient without mutation testing:** Modular `gpt-4o-mini` reaches **80.0%** golden acceptance (24/30) but kills only **12–15/86** mutants (19.6%–25.8% valid avg) due to shallow per-requirement checks, exposing a clear verification-strength staircase across model tiers.
- **Better cost efficiency per passing testbench:** Modular E4 reduces **cost per golden-accepted testbench by 47%–57%** on small/mid models: `deepseek-v4-flash` ($0.0725 → **$0.0384**, -47.0%), `gpt-4o-mini` ($0.1180 → **$0.0511**, -56.7%), and `deepseek-v4-pro` ($0.4557 → **$0.2412**, -47.1%).
- **All modular `deepseek-v4-flash` golden failures occur on audited issue designs:** Across Modular E2, E3, and E4 combined, 0 of the 11 clean designs failed golden acceptance; 100% of failures occurred on designs with documented spec–RTL discrepancies or RTL quirks in [`docs/fixme30_issues.md`](fixme30_issues.md).

---

## 1. Main FixMe-30 Results Summary — R1 vs. R2 (`deepseek-v4-flash`, `n = 30`)

| Configuration | Feedback Mechanism | Compile Pass | Golden RTL Accept | False-Pos. Rate | Avg Mutation Score (Valid Trials) | Mutants Killed (Accepted / All 86) | Avg Code / Req / Func Cov. | Avg Missed Scen. | API Cost (USD) | Cost / Accepted |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Reference TBs** | Human/AI-validated oracle (`golden/tb/`) | 30/30 (100.0%) | 30/30 (100.0%) | 0.0% | — *(75/86 detected)* | 75/86 | 96.4% / 98.8% / 95.3% | 0.00 | — | — |
| **E1 Single-File** | Monolithic | 27/30 (90.0%) | **5/30 (16.7%)** | 80.8% (n=26) | 100.0% (n=4) | 10/11 (10/86) | 100.0% / 100.0% / 96.8% | 0.40 | $0.3073 | **$0.0615** |
| **E2 Single-File** | Requirement Groups | 28/30 (93.3%) | **5/30 (16.7%)** | 80.0% (n=25) | 100.0% (n=4) | 10/11 (10/86) | 100.0% / 100.0% / 98.6% | 0.40 | $0.3721 | **$0.0744** |
| **E3 Single-File** | Req. Code Coverage | 27/30 (90.0%) | **7/30 (23.3%)** | 70.8% (n=24) | 100.0% (n=5) | 13/17 (13/86) | 100.0% / 100.0% / 95.8% | 0.71 | $0.3874 | **$0.0553** |
| **E4 Single-File** | Functional Coverage | 28/30 (93.3%) | **5/30 (16.7%)** | 80.0% (n=25) | 86.7% (n=5) | 9/11 (9/86) | 100.0% / 100.0% / 100.0% | 0.00 | $0.3627 | **$0.0725** |
| **E2 Modular** | Per-Req + Req. Groups | 30/30 (100.0%) | **23/30 (76.7%)** | 20.7% (n=29) | 65.8% (n=20) | 39/65 (39/86) | 87.5% / 93.5% / 77.4% | 14.65 | $1.0831 | **$0.0471** |
| **E3 Modular** | Per-Req + Code Cov. | 30/30 (100.0%) | **25/30 (83.3%)** | 16.7% (n=30) | 59.4% (n=23) | 39/71 (39/86) | 84.2% / 90.7% / 74.1% | 15.72 | $1.0867 | **$0.0435** |
| **E4 Modular** | Per-Req + Func. Cov. | 30/30 (100.0%) | **25/30 (83.3%)** | 10.7% (n=28) | 60.6% (n=22) | 39/71 (39/86) | 84.7% / 92.1% / 74.8% | 16.00 | $0.9604 | **$0.0384** |

*Notes:*
- *Coverage, mutation, and missed-scenario metrics are computed over golden-accepted testbenches only.*
- *`Avg Mutation Score (Valid Trials)` excludes accepted trials where at least one mutant produced an inconclusive/invalid outcome (e.g., `mix_columns`, `spi_master`, and some `bresenham_line` / `idex_stage` trials), while `Mutants Killed` counts all confirmed kills across accepted trials.*
- *`False-Pos. Rate` is the fraction of evaluable compiled testbenches that failed against golden RTL.*

---

## 2. Golden RTL Acceptance by Complexity Tier (R1 vs. R2, `deepseek-v4-flash`)

| Configuration | Level 1 (10) | Level 2 (10) | Level 3 (10) | Total (30) | Avg Turns | LLM Wall Time | Sim Wall Time |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **E1 Single-File** | 5/10 | 0/10 | 0/10 | **5/30 (16.7%)** | 4.53 | 38.4 min | 47.6 s |
| **E2 Single-File** | 5/10 | 0/10 | 0/10 | **5/30 (16.7%)** | 1.93 | 49.5 min | 6.3 s |
| **E3 Single-File** | 6/10 | 1/10 | 0/10 | **7/30 (23.3%)** | 1.90 | 47.3 min | 66.3 s |
| **E4 Single-File** | 5/10 | 0/10 | 0/10 | **5/30 (16.7%)** | 1.90 | 41.4 min | 31.1 s |
| **E2 Modular** | 9/10 | 6/10 | 8/10 | **23/30 (76.7%)** | 2.87 | 141.9 min | 414.6 s |
| **E3 Modular** | 10/10 | 7/10 | 8/10 | **25/30 (83.3%)** | 2.83 | 122.9 min | 305.3 s |
| **E4 Modular** | 10/10 | 7/10 | 8/10 | **25/30 (83.3%)** | 2.83 | 131.3 min | 562.6 s |

---

## 3. Modular vs. Single-File Cost & Efficiency Comparison (`deepseek-v4-flash`)

| Pair | Golden Accept Delta | Token Ratio (Mod / Single) | API Cost Ratio (Mod / Single) | Cost / Accepted (Single → Mod) | Cost / Accepted Change |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **E2 (Req. Groups)** | 5/30 → **23/30** (+18) | 3.02× | 2.91× | $0.0744 → **$0.0471** | **-36.7%** |
| **E3 (Req. Code Cov.)** | 7/30 → **25/30** (+18) | 2.98× | 2.80× | $0.0553 → **$0.0435** | **-21.5%** |
| **E4 (Functional Cov.)** | 5/30 → **25/30** (+20) | 3.14× | 2.65× | $0.0725 → **$0.0384** | **-47.0%** |

---

## 4. Design-by-Design Results Matrix (All 30 FixMe-30 Designs)

Cell format for passing trials: **`PASS (killed/total, func%)`**. Other statuses: `FAIL` (compiled but failed golden RTL simulation), `CE` (compilation error). An asterisk (`*`) on `killed/total` indicates at least one mutant was invalid/inconclusive (`mutation_score = N/A`).

| # | Design | Tier | Audit Issue? | Ref TB (Code / Func) | E1 Single | E2 Single | E3 Single | E4 Single | E2 Modular | E3 Modular | E4 Modular |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 1 | `dffr_async` | L1 | No | 100% / 100% | PASS (2/2, 90%) | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) |
| 2 | `raminfr` | L1 | No | 100% / 100% | PASS (1/1, 94%) | PASS (1/1, 100%) | PASS (1/1, 100%) | PASS (1/1, 100%) | PASS (1/1, 94%) | PASS (1/1, 100%) | PASS (1/1, 100%) |
| 3 | `dp_mux2es` | L1 | No | 100% / 100% | PASS (3/3, 100%) | PASS (3/3, 100%) | PASS (3/3, 100%) | PASS (3/3, 100%) | PASS (3/3, 100%) | PASS (3/3, 100%) | PASS (3/3, 100%) |
| 4 | `crc_7` | L1 | Yes | 100% / 100% | FAIL | FAIL | PASS (3/3, 71%) | FAIL | PASS (3/3, 100%) | PASS (3/3, 100%) | PASS (3/3, 100%) |
| 5 | `mix_columns` | L1 | No | 100% / 100% | PASS (2/3*, 100%) | PASS (2/3*, 93%) | PASS (2/3*, 100%) | FAIL | PASS (2/3*, 100%) | PASS (2/3*, 93%) | PASS (2/3*, 100%) |
| 6 | `alu_adder` | L1 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (1/3, 95%) | PASS (3/3, 100%) | PASS (3/3, 100%) |
| 7 | `fifo4` | L1 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (3/3, 90%) | PASS (3/3, 90%) | PASS (2/3, 81%) |
| 8 | `ziptimer` | L1 | Yes | 100% / 100% | FAIL | FAIL | FAIL | PASS (1/3, 100%) | FAIL | PASS (2/3, 96%) | PASS (2/3, 100%) |
| 9 | `a25_wishbone_buf` | L1 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (2/3, 96%) | PASS (0/3, 56%) | PASS (1/3, 56%) |
| 10 | `alu_select` | L1 | No | 100% / 100% | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) | PASS (1/2, 100%) | PASS (2/2, 100%) | PASS (2/2, 100%) |
| 11 | `rtcdate` | L2 | Yes | 88% / 77% | FAIL | FAIL | FAIL | FAIL | FAIL | PASS (3/3, 70%) | PASS (3/3, 67%) |
| 12 | `idex_stage` | L2 | No | 100% / 100% | CE | FAIL | PASS (0/3*, 100%) | FAIL | PASS (0/3, 56%) | PASS (0/3, 76%) | PASS (0/3, 88%) |
| 13 | `p16c5x_alu` | L2 | Yes | 100% / 95% | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| 14 | `vga_controller` | L2 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (2/3, 40%) | PASS (0/3, 40%) | FAIL |
| 15 | `wishbonearb` | L2 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (3/3, 97%) | PASS (3/3, 92%) | PASS (3/3, 67%) |
| 16 | `uart_rxsm` | L2 | Yes | 100% / 95% | FAIL | FAIL | FAIL | FAIL | PASS (2/3, 27%) | FAIL | PASS (3/3, 22%) |
| 17 | `generic_fifo_ctrl` | L2 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (3/3, 100%) | PASS (2/3, 94%) | PASS (2/3, 89%) |
| 18 | `spixif` | L2 | Yes | 98% / 100% | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL | PASS (0/3, 64%) |
| 19 | `fpu_sub` | L2 | No | 57% / 91% | FAIL | FAIL | FAIL | FAIL | PASS (1/3, 96%) | PASS (0/3, 98%) | PASS (1/3, 98%) |
| 20 | `i2c_slave_model` | L2 | Yes | 100% / 100% | FAIL | FAIL | FAIL | FAIL | FAIL | PASS (0/3, 31%) | FAIL |
| 21 | `ima_adpcm_dec` | L3 | Yes | 97% / 100% | FAIL | FAIL | FAIL | FAIL | PASS (2/3, 78%) | PASS (3/3, 80%) | PASS (2/3, 95%) |
| 22 | `omsp_register_file` | L3 | No | 100% / 87% | FAIL | CE | CE | CE | PASS (3/3, 69%) | PASS (3/3, 54%) | PASS (3/3, 72%) |
| 23 | `spi_master` | L3 | Yes | 98% / 100% | FAIL | FAIL | FAIL | CE | PASS (1/3*, 89%) | PASS (0/3*, 53%) | PASS (1/3*, 62%) |
| 24 | `bresenham_line` | L3 | No | 100% / 91% | CE | FAIL | FAIL | FAIL | PASS (0/3*, 69%) | PASS (1/3, 66%) | PASS (0/3*, 69%) |
| 25 | `async_fifo` | L3 | Yes | 100% / 97% | CE | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| 26 | `aximwr2wbsp` | L3 | Yes | 100% / 100% | FAIL | FAIL | CE | FAIL | FAIL | FAIL | FAIL |
| 27 | `fpu_addsub` | L3 | No | 100% / 66% | FAIL | FAIL | FAIL | FAIL | PASS (1/3, 53%) | PASS (0/3, 42%) | PASS (0/3, 53%) |
| 28 | `mdio_slave` | L3 | Yes | 100% / 100% | FAIL | CE | FAIL | FAIL | PASS (3/3, 74%) | PASS (3/3, 81%) | PASS (0/3, 11%) |
| 29 | `mt48lc8m16a2` | L3 | No | 56% / 64% | FAIL | FAIL | FAIL | FAIL | PASS (0/3, 48%) | PASS (0/3, 27%) | PASS (0/3, 71%) |
| 30 | `ae18_core` | L3 | Yes | 98% / 98% | FAIL | FAIL | CE | FAIL | PASS (0/3, 8%) | PASS (0/3, 12%) | PASS (0/3, 5%) |


---

## 5. R3 Cross-Model Results (Complete — All 21/21 R3 Runs)

Extending R1/R2 across three additional models (**28/28 total experiments complete** across R1, R2, and R3): **`anthropic/claude-sonnet-5.5`** (`fixme15`, 7/7 complete, `reasoning.effort="low"`), **`openai/gpt-4o-mini`** (`fixme30`, 7/7 complete), and **`deepseek/deepseek-v4-pro`** (`fixme30`, 7/7 complete, `reasoning.enabled=false`).

### 5.1 Claude Sonnet 5.5 (`fixme15`, `n = 15` designs, 43 held-out mutants — Complete 7/7)

| Configuration | Mode | Compile Pass | Golden RTL Accept (L1, L2, L3) | False-Pos. Rate | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Missed Scen. | API Cost | Cost / Accepted |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **E1 Single-File** | Single | 15/15 (100.0%) | **11/15 (73.3%)** (5/5, 3/5, 3/5) | 26.7% (n=15) | 26/43 (92.6%) | 99.7% / 100.0% / 94.1% | 2.45 | $2.42 | $0.2196 |
| **E2 Single-File** | Single | 15/15 (100.0%) | **10/15 (66.7%)** (5/5, 3/5, 2/5) | 33.3% (n=15) | 27/43 (96.7%) | 100.0% / 100.0% / 98.6% | 0.50 | $3.75 | $0.3747 |
| **E3 Single-File** | Single | 15/15 (100.0%) | **11/15 (73.3%)** (5/5, 4/5, 2/5) | 21.4% (n=14) | 28/43 (90.9%) | 99.9% / 100.0% / 99.4% | 0.36 | $3.36 | $0.3058 |
| **E4 Single-File** | Single | 14/15 (93.3%) | **10/15 (66.7%)** (5/5, 3/5, 2/5) | 28.6% (n=14) | 27/43 (96.7%) | 100.0% / 100.0% / 100.0% | 0.00 | $3.38 | $0.3384 |
| **E2 Modular** | Per-Req | 15/15 (100.0%) | **14/15 (93.3%)** (4/5, 5/5, 5/5) | 0.0% (n=14) | 35/43 (85.7%) | 98.7% / 99.1% / 96.8% | 1.07 | $9.03 | $0.6452 |
| **E3 Modular** | Per-Req | 15/15 (100.0%) | **15/15 (100.0%)** (5/5, 5/5, 5/5) | 0.0% (n=15) | **37/43 (90.5%)** | 96.8% / 99.2% / 97.6% | 0.93 | $9.63 | $0.6417 |
| **E4 Modular** | Per-Req | 15/15 (100.0%) | **15/15 (100.0%)** (5/5, 5/5, 5/5) | 0.0% (n=15) | **37/43 (86.7%)** | 96.6% / 99.2% / 96.9% | 1.13 | $9.91 | $0.6609 |

### 5.2 GPT-4o-mini & DeepSeek-v4-pro (`fixme30`, `n = 30` designs, 86 held-out mutants — Complete 7/7 Each)

#### 5.2.1 `openai/gpt-4o-mini` (`fixme30`, Complete 7/7)

| Configuration | Mode | Compile Pass | Golden RTL Accept (L1, L2, L3) | False-Pos. Rate | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Missed Scen. | API Cost | Cost / Accepted |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **E1 Single-File** | Single | 25/30 (83.3%) | **4/30 (13.3%)** (4/10, 0/10, 0/10) | 80.0% (n=20) | 6/86 (66.7%) | 87.5% / 87.5% / 67.8% | 8.75 | $0.25 | $0.0632 |
| **E2 Single-File** | Single | 23/30 (76.7%) | **2/30 (6.7%)** (2/10, 0/10, 0/10) | 90.9% (n=22) | 4/86 (75.0%) | 100.0% / 100.0% / 93.5% | 3.00 | $0.35 | $0.1761 |
| **E3 Single-File** | Single | 21/30 (70.0%) | **2/30 (6.7%)** (2/10, 0/10, 0/10) | 88.9% (n=18) | 4/86 (75.0%) | 100.0% / 100.0% / 96.7% | 1.50 | $0.37 | $0.1825 |
| **E4 Single-File** | Single | 21/30 (70.0%) | **3/30 (10.0%)** (3/10, 0/10, 0/10) | 82.3% (n=17) | 7/86 (88.9%) | 100.0% / 100.0% / 100.0% | 0.00 | $0.35 | $0.1180 |
| **E2 Modular** | Per-Req | 30/30 (100.0%) | **21/30 (70.0%)** (9/10, 5/10, 7/10) | 30.0% (n=30) | **15/86 (25.8%)** | 69.8% / 70.8% / 43.7% | 31.10 | $1.18 | $0.0563 |
| **E3 Modular** | Per-Req | 30/30 (100.0%) | **22/30 (73.3%)** (8/10, 6/10, 8/10) | 26.7% (n=30) | **15/86 (25.4%)** | 71.0% / 74.6% / 48.3% | 20.82 | $1.19 | $0.0539 |
| **E4 Modular** | Per-Req | 30/30 (100.0%) | **24/30 (80.0%)** (9/10, 7/10, 8/10) | 17.2% (n=29) | 12/86 (19.6%) | 67.9% / 71.3% / 46.8% | 26.38 | $1.23 | $0.0511 |

#### 5.2.2 `deepseek/deepseek-v4-pro` (`fixme30`, `reasoning.enabled=false`, Complete 7/7)

| Configuration | Mode | Compile Pass | Golden RTL Accept (L1, L2, L3) | False-Pos. Rate | Mutants Killed (Valid Avg) | Code / Req / Func Cov. | Missed Scen. | API Cost | Cost / Accepted |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **E1 Single-File** | Single | 26/30 (86.7%) | **5/30 (16.7%)** (5/10, 0/10, 0/10) | 77.3% (n=22) | 11/86 (100.0%) | 100.0% / 100.0% / 98.8% | 0.20 | $1.79 | $0.3580 |
| **E2 Single-File** | Single | 24/30 (80.0%) | **5/30 (16.7%)** (4/10, 1/10, 0/10) | 76.2% (n=21) | 11/86 (100.0%) | 100.0% / 100.0% / 100.0% | 0.00 | $2.57 | $0.5130 |
| **E3 Single-File** | Single | 23/30 (76.7%) | **1/30 (3.3%)** (1/10, 0/10, 0/10) | 95.2% (n=21) | 3/86 (100.0%) | 100.0% / 100.0% / 100.0% | 0.00 | $2.50 | $2.4969 |
| **E4 Single-File** | Single | 29/30 (96.7%) | **4/30 (13.3%)** (3/10, 1/10, 0/10) | 85.7% (n=28) | 8/86 (83.3%) | 100.0% / 100.0% / 100.0% | 0.00 | $1.82 | $0.4557 |
| **E2 Modular** | Per-Req | 30/30 (100.0%) | **28/30 (93.3%)** (10/10, 10/10, 8/10) | 3.5% (n=29) | **44/86 (62.3%)** | 86.8% / 90.3% / 72.8% | 16.30 | $6.37 | $0.2276 |
| **E3 Modular** | Per-Req | 30/30 (100.0%) | **24/30 (80.0%)** (10/10, 6/10, 8/10) | 17.2% (n=29) | 35/86 (58.7%) | 86.1% / 91.7% / 74.9% | 15.92 | $6.90 | $0.2876 |
| **E4 Modular** | Per-Req | 30/30 (100.0%) | **27/30 (90.0%)** (9/10, 10/10, 8/10) | 10.0% (n=30) | **44/86 (60.0%)** | 87.9% / 91.8% / 77.4% | 9.37 | $6.51 | $0.2412 |

### 5.3 Apples-to-Apples Cross-Model Comparison on `fixme15` (`n = 15`, 43 held-out mutants)

Slicing the 30-design runs to the exact 15 designs in [`fixme15`](../configs/designs/fixme15.yaml) enables direct comparison across all four model capability tiers:

| Feedback Config | GPT-4o-mini (Accept / Mutants) | DeepSeek-v4-flash (Accept / Mutants) | DeepSeek-v4-pro (Accept / Mutants) | Claude Sonnet 5.5 (Accept / Mutants) |
| :--- | :---: | :---: | :---: | :---: |
| **E1 Single-File** | 3/15 (20.0%) · 6/43 | 3/15 (20.0%) · 7/43 | 3/15 (20.0%) · 7/43 | **11/15 (73.3%) · 26/43** |
| **E2 Single-File** | 2/15 (13.3%) · 4/43 | 3/15 (20.0%) · 7/43 | 3/15 (20.0%) · 8/43 | **10/15 (66.7%) · 27/43** |
| **E3 Single-File** | 2/15 (13.3%) · 4/43 | 5/15 (33.3%) · 10/43 | 1/15 (6.7%) · 3/43 | **11/15 (73.3%) · 28/43** |
| **E4 Single-File** | 3/15 (20.0%) · 7/43 | 4/15 (26.7%) · 8/43 | 3/15 (20.0%) · 7/43 | **10/15 (66.7%) · 27/43** |
| **E2 Modular** | 11/15 (73.3%) · 10/43 | 13/15 (86.7%) · 26/43 | **15/15 (100.0%)** · 27/43 | 14/15 (93.3%) · **35/43** |
| **E3 Modular** | 12/15 (80.0%) · 11/43 | 13/15 (86.7%) · 27/43 | 13/15 (86.7%) · 19/43 | **15/15 (100.0%) · 37/43** |
| **E4 Modular** | 12/15 (80.0%) · 11/43 | 14/15 (93.3%) · 26/43 | **15/15 (100.0%)** · 29/43 | **15/15 (100.0%) · 37/43** |

> **Headline Cross-Model Takeaway:** Modular per-requirement decomposition dramatically outperforms monolithic generation across **every** model tier — elevating both `deepseek-v4-flash` (**14/15 = 93.3%**, **26/43** mutants) and `deepseek-v4-pro` (**15/15 = 100.0%**, **29/43** mutants; **28/30 = 93.3%**, **44/86** on `fixme30`) past a frontier model running monolithically (`claude-sonnet-5.5` single-file: **10–11/15 = 66.7–73.3%**, **26–28/43** mutants). Combining frontier capability *with* modular decomposition + E3/E4 feedback achieves **15/15 (100.0%) golden acceptance** and **37/43 (86.0%) mutants killed**, while `gpt-4o-mini` highlights the verification-strength trade-off: modular decomposition boosts its golden acceptance to **24/30 (80.0%)**, yet it kills only **12–15/86** mutants due to shallow per-requirement assertions.

### 5.4 Computational Cost & Wall-Time Breakdown (§4.1.4 — All 28 Completed Runs)

| Model (Suite) | Config | Avg Turns | LLM Calls | Total Tokens | API Cost | Cost / Accepted | LLM Wall Time | Sim Wall Time |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| DeepSeek-v4-flash (`fixme30`) | E1 Single | 4.53 | 242 | 2,356,002 | $0.31 | $0.0615 | 38.4 min | 47.6 s |
| DeepSeek-v4-flash (`fixme30`) | E2 Single | 1.93 | 238 | 2,965,811 | $0.37 | $0.0744 | 49.5 min | 6.3 s |
| DeepSeek-v4-flash (`fixme30`) | E3 Single | 1.90 | 222 | 3,049,331 | $0.39 | $0.0553 | 47.3 min | 66.3 s |
| DeepSeek-v4-flash (`fixme30`) | E4 Single | 1.90 | 236 | 2,903,746 | $0.36 | $0.0725 | 41.4 min | 31.1 s |
| DeepSeek-v4-flash (`fixme30`) | E2 Modular | 2.87 | 1,156 | 8,966,488 | $1.08 | $0.0471 | 141.9 min | 414.6 s |
| DeepSeek-v4-flash (`fixme30`) | E3 Modular | 2.83 | 1,170 | 9,087,497 | $1.09 | $0.0435 | 122.9 min | 305.3 s |
| DeepSeek-v4-flash (`fixme30`) | E4 Modular | 2.83 | 1,165 | 9,114,300 | $0.96 | $0.0384 | 131.3 min | 562.6 s |
| GPT-4o-mini (`fixme30`) | E1 Single | 4.63 | 248 | 1,390,006 | $0.25 | $0.0632 | 39.9 min | 182.2 s |
| GPT-4o-mini (`fixme30`) | E2 Single | 1.97 | 260 | 1,963,602 | $0.35 | $0.1761 | 55.4 min | 125.1 s |
| GPT-4o-mini (`fixme30`) | E3 Single | 1.97 | 262 | 2,026,937 | $0.37 | $0.1825 | 55.0 min | 264.3 s |
| GPT-4o-mini (`fixme30`) | E4 Single | 2.07 | 254 | 1,972,606 | $0.35 | $0.1180 | 60.4 min | 103.7 s |
| GPT-4o-mini (`fixme30`) | E2 Modular | 2.93 | 1,201 | 6,750,926 | $1.18 | $0.0563 | 180.2 min | 648.8 s |
| GPT-4o-mini (`fixme30`) | E3 Modular | 2.87 | 1,191 | 6,747,856 | $1.19 | $0.0539 | 183.1 min | 994.9 s |
| GPT-4o-mini (`fixme30`) | E4 Modular | 2.93 | 1,221 | 6,948,347 | $1.23 | $0.0511 | 199.8 min | 833.7 s |
| DeepSeek-v4-pro (`fixme30`) | E1 Single | 4.47 | 238 | 3,003,046 | $1.79 | $0.3580 | 139.0 min | 60.0 s |
| DeepSeek-v4-pro (`fixme30`) | E2 Single | 1.93 | 244 | 4,235,822 | $2.57 | $0.5130 | 169.9 min | 31.1 s |
| DeepSeek-v4-pro (`fixme30`) | E3 Single | 1.97 | 262 | 4,263,575 | $2.50 | $2.4969 | 182.9 min | 29.4 s |
| DeepSeek-v4-pro (`fixme30`) | E4 Single | 1.97 | 250 | 4,220,339 | $1.82 | $0.4557 | 231.1 min | 125.8 s |
| DeepSeek-v4-pro (`fixme30`) | E2 Modular | 2.87 | 1,157 | 11,616,376 | $6.37 | $0.2276 | 532.1 min | 849.7 s |
| DeepSeek-v4-pro (`fixme30`) | E3 Modular | 2.90 | 1,181 | 11,978,267 | $6.90 | $0.2876 | 521.9 min | 718.4 s |
| DeepSeek-v4-pro (`fixme30`) | E4 Modular | 2.87 | 1,171 | 11,651,408 | $6.51 | $0.2412 | 493.2 min | 640.4 s |
| Claude Sonnet 5.5 (`fixme15`) | E1 Single | 2.60 | 63 | 603,925 | $2.42 | $0.2196 | 16.0 min | 1.0 s |
| Claude Sonnet 5.5 (`fixme15`) | E2 Single | 1.80 | 79 | 964,160 | $3.75 | $0.3747 | 23.1 min | 14.8 s |
| Claude Sonnet 5.5 (`fixme15`) | E3 Single | 1.67 | 69 | 850,277 | $3.36 | $0.3058 | 21.1 min | 6.2 s |
| Claude Sonnet 5.5 (`fixme15`) | E4 Single | 1.73 | 71 | 864,648 | $3.38 | $0.3384 | 21.0 min | 15.6 s |
| Claude Sonnet 5.5 (`fixme15`) | E2 Modular | 2.40 | 262 | 2,304,377 | $9.03 | $0.6452 | 58.2 min | 83.3 s |
| Claude Sonnet 5.5 (`fixme15`) | E3 Modular | 2.20 | 276 | 2,460,839 | $9.63 | $0.6417 | 62.3 min | 20.3 s |
| Claude Sonnet 5.5 (`fixme15`) | E4 Modular | 2.27 | 284 | 2,534,188 | $9.91 | $0.6609 | 64.1 min | 42.4 s |

---

## 6. Reproducibility & Artifact Provenance

| Configuration | Run Folder | Git Status |
| :--- | :--- | :--- |
| **R1 — E1 Single-File (`deepseek-v4-flash`)** | `runs/r1_single_file/e1_monolithic_deepseek/2026-12-01_052711_6028ece` | Committed (`main`) |
| **R1 — E2 Single-File (`deepseek-v4-flash`)** | `runs/r1_single_file/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece` | Committed (`main`) |
| **R1 — E3 Single-File (`deepseek-v4-flash`)** | `runs/r1_single_file/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece` | Committed (`main`) |
| **R1 — E4 Single-File (`deepseek-v4-flash`)** | `runs/r1_single_file/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece` | Committed (`main`) |
| **R2 — E2 Modular (`deepseek-v4-flash`)** | `runs/r2_per_requirement/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708` | Committed (`main`) |
| **R2 — E3 Modular (`deepseek-v4-flash`)** | `runs/r2_per_requirement/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708` | Committed (`main`) |
| **R2 — E4 Modular (`deepseek-v4-flash`)** | `runs/r2_per_requirement/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14` | Committed (`main`) |
| **R3A — E1 Single-File (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e1_single_fixme30_gpt4o_mini/2026-12-05_180039_14ed713b` | Committed (`main`) |
| **R3A — E2 Single-File (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e2_single_fixme30_gpt4o_mini/2026-12-05_184429_14ed713b` | Committed (`main`) |
| **R3A — E3 Single-File (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e3_single_fixme30_gpt4o_mini/2026-12-05_194414_14ed713b` | Committed (`main`) |
| **R3A — E4 Single-File (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e4_single_fixme30_gpt4o_mini/2026-12-05_045742_e794d2a2` | Committed (`main`) |
| **R3A — E2 Modular (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b` | Committed (`main`) |
| **R3A — E3 Modular (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b` | Committed (`main`) |
| **R3A — E4 Modular (`gpt-4o-mini`)** | `runs/r3_cross_model/r3a_gpt4o_mini/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2` | Committed (`main`) |
| **R3B — E1 Single-File (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef` | Committed (`main`) |
| **R3B — E2 Single-File (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef` | Committed (`main`) |
| **R3B — E3 Single-File (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef` | Committed (`main`) |
| **R3B — E4 Single-File (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef` | Committed (`main`) |
| **R3B — E2 Modular (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef` | Committed (`main`) |
| **R3B — E3 Modular (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef` | Committed (`main`) |
| **R3B — E4 Modular (`deepseek-v4-pro`)** | `runs/r3_cross_model/r3b_deepseek_pro/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef` | Committed (`main`) |
| **R3C — E1 Single-File (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e1_single_fixme15_claude_sonnet_5_5/2026-12-05_190355_eeb0ceef` | Committed (`main`) |
| **R3C — E2 Single-File (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e2_single_fixme15_claude_sonnet_5_5/2026-12-05_191959_eeb0ceef` | Committed (`main`) |
| **R3C — E3 Single-File (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e3_single_fixme15_claude_sonnet_5_5/2026-12-05_194340_eeb0ceef` | Committed (`main`) |
| **R3C — E4 Single-File (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e4_single_fixme15_claude_sonnet_5_5/2026-12-05_200528_eeb0ceef` | Committed (`main`) |
| **R3C — E2 Modular (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef` | Committed (`main`) |
| **R3C — E3 Modular (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef` | Committed (`main`) |
| **R3C — E4 Modular (`claude-sonnet-5.5`)** | `runs/r3_cross_model/r3c_claude_sonnet_5_5/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef` | Committed (`main`) |
| **Reference Validation (§4.1.1)** | `runs/reference_validation/20261201_041002_689861` | Committed (`main`) |
