### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting fpu_sub testbench
========================================
PASS [REQ_RESET]: reset_asserted
PASS [REQ_RESET]: reset_asserted_with_enable
PASS [REQ_OPERAND_DECOMPOSITION]: enabled_operation
PASS [REQ_OPERAND_DECOMPOSITION]: enabled_with_nonzero_operands
PASS [REQ_OPERAND_DECOMPOSITION]: enabled_with_denormal_operand
PASS [REQ_OPERAND_DECOMPOSITION]: enabled_with_zero_operand
PASS [REQ_OPERAND_DECOMPOSITION]: pipeline_disabled
PASS [REQ_OPERAND_COMPARISON]: exponent_a_greater
PASS [REQ_OPERAND_COMPARISON]: exponent_a_equal
PASS [REQ_OPERAND_COMPARISON]: exponent_a_less
PASS [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_greater
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_1/testbench.sv:367: FAIL [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_equal - diff_2 should be 0, got 60000000000000
       Time: 266000 Scope: tb_fpu_sub.test_comp_equal_exp_man_a_equal
