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
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_sub__seed0/iterations/iter_0/testbench.sv:265: FAIL [REQ_OPERAND_DECOMPOSITION]: exponent_2 not zero when disabled, got 401
       Time: 146000 Scope: tb_fpu_sub.test_decomp_disabled
