### Requirement Group `[REQ_OPERAND_SELECTION]`
Requirement: When enabled, the module selects the smaller and larger operands based on
the comparison result. The exponent and mantissa of the smaller operand
are stored in exponent_small and mantissa_small, while those of the larger
operand are stored in exponent_large and mantissa_large. This selection
ensures that the subtraction is always performed as larger minus smaller.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_SELECTION.sv:64: FAIL: [REQ_OPERAND_SELECTION] a_greater_than_b_selection: expected exponent 1022, got 0
       Time: 40000 Scope: tb_REQ_OPERAND_SELECTION.check_result
