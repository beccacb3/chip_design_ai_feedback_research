### Requirement Group `[REQ_OPERAND_ALIGNMENT]`
Requirement: When the enable signal is asserted, the module must align the mantissas of the two operands
by shifting the smaller operand's mantissa right by the exponent difference. The hidden bit
must be included for normalized numbers, and bits shifted out must be tracked for rounding.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:83: warning: task definition for "do_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:106: warning: task definition for "test_no_alignment_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:145: warning: task definition for "test_alignment_shift" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:270: error: 'a' has already been declared in this scope.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:160:      : It was declared here as a variable.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:270: error: 'b' has already been declared in this scope.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:160:      : It was declared here as a variable.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:159: warning: task definition for "test_bits_shifted_out" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:354: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:354: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:342: warning: task definition for "test_no_bits_shifted_out" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:378: warning: task definition for "test_small_operand_zero_exponent" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:406: warning: task definition for "test_small_operand_nonzero_exponent" has an empty port declaration list!
