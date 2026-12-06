### Requirement Group `[REQ_OPERAND_SELECTION]`
Requirement: When enabled, the module selects the smaller and larger operands based on
the comparison result. The exponent and mantissa of the smaller operand
are stored in exponent_small and mantissa_small, while those of the larger
operand are stored in exponent_large and mantissa_large. This selection
ensures that the subtraction is always performed as larger minus smaller.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_OPERAND_SELECTION tests...
Test: a_greater_than_b_selection
Test: a_less_than_b_selection
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_SELECTION.sv:151: FAIL: [REQ_OPERAND_SELECTION] Sign mismatch. opa=3ff0000000000000, opb=c014000000000000, expected_sign=1, got=0
       Time: 275000 Scope: tb_REQ_OPERAND_SELECTION.check_operand_selection
