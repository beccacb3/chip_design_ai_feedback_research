# Reference Testbench Validation

## Purpose

Reference testbenches provide comparison artifacts for evaluating
agent-generated hardware testbenches across the FIXME benchmark.

The references are self-checking SystemVerilog testbenches that
exercise selected behaviors from the design specifications and
golden RTL implementations.

## Reference development

The following 15 designs were assigned to this contributor.

### Level 1
- dffr_async
- alu_select
- raminfr
- dp_mux2es
- alu_adder

### Level 2
- rtcdate
- p16c5x_alu
- generic_fifo_ctrl
- fpu_sub
- uart_rxsm

### Level 3
- omsp_register_file
- async_fifo
- bresenham_line
- fpu_addsub
- mt48lc8m16a2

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

Date: 2026-11-30

- Compilation success: 15/15
- Golden RTL acceptance: 15/15
- Mean requirement-mapped code coverage: 93.4%
- Mean requirement-group coverage: 97.6%
- Mean functional coverage: 88.2%
- Framework regression tests: 63/63 passed

All coverage means are calculated across the 15 references.

Production evaluation results:
runs/reference_validation/20261130_132409_403918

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
- Known specification-RTL discrepancies are documented
  separately under known_discrepancies/.
- Mutation effectiveness remains pending until the
  complete validated mutation dataset is available.
- Exhaustive runtime reachability of all coverage probes
  has not been established.

Coverage gaps are retained and reported rather than
removed to increase measured scores.
