### Requirement Group `[REQ_OPERAND_SELECTION]`
Requirement: When enabled, the module selects the smaller and larger operands based on
the comparison result. The exponent and mantissa of the smaller operand
are stored in exponent_small and mantissa_small, while those of the larger
operand are stored in exponent_large and mantissa_large. This selection
ensures that the subtraction is always performed as larger minus smaller.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_OPERAND_SELECTION tests...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_SELECTION.sv:218: FAIL: [REQ_OPERAND_SELECTION] a_greater_than_b_selection_case3: Swapped operands should produce same magnitude. Original: diff=00000000000000 exp=1022, Swapped: diff=00000000000000 exp=   0
       Time: 145000 Scope: tb_REQ_OPERAND_SELECTION.check_operand_selection
