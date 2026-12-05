# FixMe-30 Experimentation Results

Consolidated experimental results across the 30-design [`fixme30`](../configs/designs/fixme30.yaml) benchmark suite (10 Level 1, 10 Level 2, 10 Level 3), comparing single-file feedback configurations (**E1–E4**) against modular per-requirement decomposition (**Modular E2–E4**), reference testbenches, and exploratory pilots.

> **Model & Reproducibility**: All full 30-design FixMe-30 runs used `deepseek/deepseek-v4-flash-0731` via OpenRouter at `temperature=0` with `seed=0`, evaluated against the same 30 golden RTL designs and 86 held-out rule-based RTL mutants (`golden/mutants/`). For spec–RTL discrepancies affecting golden acceptance, see [`docs/fixme30_issues.md`](fixme30_issues.md).

## Key Takeaways

- **Single-file E1–E4 plateau early:** Compilation succeeds on 90.0%–93.3% of designs, but golden RTL acceptance stays low at **16.7%–23.3%** (5/30 to 7/30), succeeding almost exclusively on Level 1 designs (0/10 on Level 3 across all four single-file runs).
- **Per-requirement modularity delivers a ~4×–5× jump in acceptance:** Modular E2, E3, and E4 reach **100% compilation** and **76.7%–83.3% golden RTL acceptance** (23/30 to 25/30), including **8/10 on Level 3** designs.
- **More total faults caught, with lower per-accepted averages due to harder designs:** Single-file runs detect only **9–13 / 86** held-out mutants overall (concentrated on easy L1 designs), whereas modular runs detect **39 / 86** overall across much harder L2/L3 designs (mean mutation score 59.4%–65.8% across fully evaluable accepted trials).
- **Better cost efficiency per passing testbench:** Modular runs use ~3.0×–3.1× the tokens and ~2.6×–2.9× the API spend of single-file runs, but reduce **cost per golden-accepted testbench by 21%–47%** (down to **$0.0384/accepted** for Modular E4 vs. **$0.0725/accepted** for Single-File E4).
- **All modular golden-acceptance failures occur on audited issue designs:** Across Modular E2, E3, and E4 combined, 0 of the 11 clean (`None`) designs failed golden acceptance; every failure occurred on designs with documented spec–RTL discrepancies or RTL quirks in [`docs/fixme30_issues.md`](fixme30_issues.md).

---

## 1. Main FixMe-30 Results Summary (`n = 30` designs)

| Configuration | Feedback Mechanism | Compile Pass | Golden RTL Accept | False-Pos. Rate | Avg Mutation Score (Valid Trials) | Mutants Killed (Accepted / All 86) | Avg Code Cov. | Avg Req. Group Cov. | Avg Func. Cov. | LLM Calls | Total Tokens | API Cost (USD) | Cost / Accepted |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Reference TBs** | Human/AI-validated oracle (`golden/tb/`) | 30/30 (100.0%) | 30/30 (100.0%) | 0.0% | — *(75/86 detected)* | 75/86 | 96.4% | 98.8% | 95.3% | — | — | — | — |
| **E1 Single-File** | Monolithic | 27/30 (90.0%) | **5/30 (16.7%)** | 80.8% (n=26) | 100.0% (n=4) | 10/11 (10/86) | 100.0% | 100.0% | 96.8% | 242 | 2,356,002 | $0.3073 | **$0.0615** |
| **E2 Single-File** | Requirement Groups | 28/30 (93.3%) | **5/30 (16.7%)** | 80.0% (n=25) | 100.0% (n=4) | 10/11 (10/86) | 100.0% | 100.0% | 98.6% | 238 | 2,965,811 | $0.3721 | **$0.0744** |
| **E3 Single-File** | Req. Code Coverage | 27/30 (90.0%) | **7/30 (23.3%)** | 70.8% (n=24) | 100.0% (n=5) | 13/17 (13/86) | 100.0% | 100.0% | 95.8% | 222 | 3,049,331 | $0.3874 | **$0.0553** |
| **E4 Single-File** | Functional Coverage | 28/30 (93.3%) | **5/30 (16.7%)** | 80.0% (n=25) | 86.7% (n=5) | 9/11 (9/86) | 100.0% | 100.0% | 100.0% | 236 | 2,903,746 | $0.3627 | **$0.0725** |
| **E2 Modular** | Per-Req + Req. Groups | 30/30 (100.0%) | **23/30 (76.7%)** | 20.7% (n=29) | 65.8% (n=20) | 39/65 (39/86) | 87.5% | 93.5% | 77.4% | 1,156 | 8,966,488 | $1.0831 | **$0.0471** |
| **E3 Modular** | Per-Req + Code Cov. | 30/30 (100.0%) | **25/30 (83.3%)** | 16.7% (n=30) | 59.4% (n=23) | 39/71 (39/86) | 84.2% | 90.7% | 74.1% | 1,170 | 9,087,497 | $1.0867 | **$0.0435** |
| **E4 Modular** | Per-Req + Func. Cov. | 30/30 (100.0%) | **25/30 (83.3%)** | 10.7% (n=28) | 60.6% (n=22) | 39/71 (39/86) | 84.7% | 92.1% | 74.8% | 1,165 | 9,114,300 | $0.9604 | **$0.0384** |

*Notes:*
- *Coverage and mutation metrics are computed over golden-accepted testbenches only.*
- *`Avg Mutation Score (Valid Trials)` excludes accepted trials where at least one mutant produced an inconclusive/invalid outcome (e.g., `mix_columns`, `spi_master`, and some `bresenham_line` / `idex_stage` trials), while `Mutants Killed` counts all confirmed kills across accepted trials.*
- *`False-Pos. Rate` is the fraction of evaluable compiled testbenches that failed against golden RTL.*

---

## 2. Golden RTL Acceptance by Complexity Tier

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

## 3. Modular vs. Single-File Cost & Efficiency Comparison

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

## 5. Pilot, A/B, and Exploratory Runs

| Run | Scope / Description | Model | Trials | Compile Pass | Golden Accept | Avg Mutation | Total Tokens | API Cost (USD) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **A/B Clean-3 E4 Baseline** | Single-file E4 on 3 clean designs | `deepseek/deepseek-v4-flash-0731` | 3 | 3/3 (100.0%) | 1/3 (33.3%) | 100.0% | 244,806 | $0.0316 |
| **A/B Clean-3 E4 Modular** | Per-req E4 on same 3 clean designs | `deepseek/deepseek-v4-flash-0731` | 3 | 3/3 (100.0%) | 2/3 (66.7%) | 100.0% | 407,302 | $0.0558 |
| **E5 Pilot (Mutation Feedback)** | Black-box `feedback_mutants/` on 3 designs (`raminfr`, `uart_rxsm`, `async_fifo`) | `deepseek/deepseek-v4-flash-0731` | 3 | 3/3 (100.0%) | 1/3 (33.3%) | 100.0% | 198,224 | $0.0215 |
| **E5 Case Study (`ziptimer`)** | Diagnostic E5 single-design run | `deepseek/deepseek-v4-flash-0731` | 1 | 1/1 (100.0%) | 0/1 (0.0%) | N/A | 100,386 | $0.0108 |
| **Early E1 (GPT-4o)** | Initial 4-design validation (`openai/gpt-4o-2024-08-06`) | `openai/gpt-4o-2024-08-06` | 4 | 4/4 (100.0%) | 3/4 (75.0%) | 75.0% | 108,292 | $0.3026 |
| **Early E4 (GPT-4o)** | Initial 4-design validation (`openai/gpt-4o-2024-08-06`) | `openai/gpt-4o-2024-08-06` | 4 | 4/4 (100.0%) | 4/4 (100.0%) | 87.5% | 30,220 | $0.1072 |

---

## 6. Reproducibility & Artifact Provenance

| Configuration | Run Folder | Git Status |
| :--- | :--- | :--- |
| **E1 Single-File** | `runs/e1_monolithic_deepseek/2026-12-01_052711_6028ece` | Committed (`main`) |
| **E2 Single-File** | `runs/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece` | Committed (`main`) |
| **E3 Single-File** | `runs/e3_req_code_coverage_deepseek/2026-12-01_063749_6028ece` | Committed (`main`) |
| **E4 Single-File** | `runs/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece` | Committed (`main`) |
| **E2 Modular** | `runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708` | Local run (Dec 4) |
| **E3 Modular** | `runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708` | Local run (Dec 4) |
| **E4 Modular** | `runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14` | Committed (`main`) |
| **Reference Validation** | `runs/reference_validation/20261201_041002_689861` | Committed (`main`) |
