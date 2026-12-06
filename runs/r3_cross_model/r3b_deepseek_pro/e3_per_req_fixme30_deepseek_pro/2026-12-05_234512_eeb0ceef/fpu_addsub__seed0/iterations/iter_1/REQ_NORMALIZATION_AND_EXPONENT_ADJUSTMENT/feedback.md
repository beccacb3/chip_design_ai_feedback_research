### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When the enable signal is asserted, the module must normalize the result of the addition or
subtraction operation. This includes adjusting the exponent for sum overflow or diff rounding
overflow, and shifting the mantissa accordingly to produce the final normalized result.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:76: warning: task definition for "wait_ready" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:89: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:186: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:186: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:184: warning: task definition for "test_addition_result" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:260: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:260: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:258: warning: task definition for "test_subtraction_result" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:322: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:322: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:323: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:323: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:324: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:324: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:321: warning: task definition for "test_sum_round_overflow" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:376: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:376: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:377: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:377: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:378: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:378: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:375: warning: task definition for "test_no_sum_round_overflow" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:429: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:429: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:430: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:430: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:431: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:431: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:428: warning: task definition for "test_diff_round_overflow" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:478: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:478: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:479: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:479: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:480: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:480: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:477: warning: task definition for "test_no_diff_round_overflow" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:531: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:531: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:532: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:532: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:530: warning: task definition for "test_rounding_modes" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:584: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:584: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:585: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:585: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:586: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:586: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:583: warning: task definition for "test_denormalized" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:611: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:611: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:610: warning: task definition for "test_special_values" has an empty port declaration list!
