# Reference Testbench Validation

## Purpose

Reference testbenches provide comparison artifacts for evaluating
agent-generated hardware testbenches across the FIXME benchmark.

The references are self-checking SystemVerilog testbenches that
exercise selected behaviors from the design specifications and
golden RTL implementations.

## Reference development

All 30 designs in `configs/designs/fixme30.yaml` now have validated reference testbenches (15 per contributor):

### Level 1 (10/10)
- `dffr_async`, `alu_select`, `raminfr`, `dp_mux2es`, `alu_adder`
- `crc_7`, `mix_columns`, `fifo4`, `ziptimer`, `a25_wishbone_buf`

### Level 2 (10/10)
- `rtcdate`, `p16c5x_alu`, `generic_fifo_ctrl`, `fpu_sub`, `uart_rxsm`
- `idex_stage`, `vga_controller`, `wishbonearb`, `spixif`, `i2c_slave_model`

### Level 3 (10/10)
- `omsp_register_file`, `async_fifo`, `bresenham_line`, `fpu_addsub`, `mt48lc8m16a2`
- `ima_adpcm_dec`, `spi_master`, `aximwr2wbsp`, `mdio_slave`, `ae18_core`

New reference testbenches were developed with AI assistance,
using the specifications and golden RTL as context, followed
by compilation and simulation-based validation.

The existing reference testbenches were retained.

These references are not independently authored formal oracles.
Development occurred after preliminary experimental observations,
which limits independence from the experimental process.

## Simulation policy

The production compilation helper supplies a default timescale
of 1ns/1ps before compiling the RTL and testbench.

Explicit source-level timescale directives retain their normal
Verilog semantics.

RTL sources precede the testbench in the compilation order.

The default timescale is an experimental convention, not a
claim that every original specification explicitly defines
these timing units.

The golden RTL and original specifications are not modified.

## Validation results

Date: 2026-12-01 (Full 30-design `fixme30` suite)

- Compilation success: 30/30 (100.0%)
- Golden RTL acceptance: 30/30 (100.0%)
- Mean requirement-mapped code coverage: 96.4%
- Mean requirement-group coverage: 98.8%
- Mean functional coverage: 95.3%
- Rule-based mutants generated & compile-verified: 86 across all 30 designs (`scripts/generate_mutants.py`); **75/86 (87.2%) detected** by the reference testbenches (remaining 11 are potentially equivalent or outside default parameter configurations)
- Framework regression tests: 93/93 passed (`make test`)

All coverage means are calculated across all 30 references. See [`docs/fixme30_issues.md`](../docs/fixme30_issues.md) for the full 30-design audit of spec–RTL discrepancies and RTL quirks.

## Limitations

- Golden RTL acceptance does not establish complete
  specification correctness.
- Requirement and functional coverage measure observed
  scenarios rather than correctness of every assertion.
- Instrumented code coverage is a proxy over supported
  requirement-mapped RTL statements, not exhaustive
  conventional simulator code coverage.
- The references primarily exercise default parameter
  configurations.
- Floating-point rounding edge cases, special values,
  fractional rasterization, off-screen clipping, FIFO
  concurrency and SDRAM timing corner cases are not
  exhaustively tested.
- Known specification–RTL discrepancies are documented
  separately under [`known_discrepancies/`](known_discrepancies/) and [`docs/fixme30_issues.md`](../docs/fixme30_issues.md).
- Of the 86 compile-verified mutants, 11 survive the reference testbenches;
  formal equivalence checking to separate truly equivalent mutants from
  untested corner cases has not been performed.
- Exhaustive runtime reachability of all coverage probes
  has not been established.

Coverage gaps are retained and reported rather than
removed to increase measured scores.
