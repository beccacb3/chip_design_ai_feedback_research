# alu_adder: Specification–RTL Discrepancy

## Observed failure

The specification-based reference testbench compiles
but fails against the original golden RTL.

Inputs:
- x = 0x00
- y = 0x00
- carry_in = 1
- ORsel = 0

Expected carry_out: 0x001
Observed carry_out: 0x000

## Root cause

The combinational always block omits carry_in from
its sensitivity list. Changing carry_in alone does
not trigger output recomputation.

## Evaluation decision

The original specification and golden RTL are preserved.

The strict reference testbench is retained as evidence.

The golden-compatible reference testbench exercises
both carry_in values with accompanying operand changes.

Isolated carry_in transitions are excluded from the
golden-compatible reference testbench.

Consequently, golden RTL acceptance does not establish
complete specification correctness for this design.
