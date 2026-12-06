### Requirement Group `[REQ_OPERAND_SELECTION]`
Requirement: When enabled, the module selects the smaller and larger operands based on
the comparison result. The exponent and mantissa of the smaller operand
are stored in exponent_small and mantissa_small, while those of the larger
operand are stored in exponent_large and mantissa_large. This selection
ensures that the subtraction is always performed as larger minus smaller.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_SELECTION.sv:121: FAIL: [REQ_OPERAND_SELECTION] exponent_small mismatch. a=4000000000000000, b=3ff0000000000000, expected=3ff, got=000
       Time: 61000 Scope: tb_REQ_OPERAND_SELECTION.check_selection
