### Requirement Group `[REQ_OPERAND_SELECTION]`
Requirement: When enabled, the module selects the smaller and larger operands based on
the comparison result. The exponent and mantissa of the smaller operand
are stored in exponent_small and mantissa_small, while those of the larger
operand are stored in exponent_large and mantissa_large. This selection
ensures that the subtraction is always performed as larger minus smaller.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_SELECTION.sv:39: FAIL: [REQ_OPERAND_SELECTION] wrong sign for swapped 4010000000000000 3ff0000000000000
       Time: 150000 Scope: tb_REQ_OPERAND_SELECTION.chk_ne
