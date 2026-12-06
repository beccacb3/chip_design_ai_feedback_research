### Requirement Group `[REQ_OPERAND_COMPARISON]`
Requirement: When enabled, the module compares the exponents and mantissas of the two
operands to determine their relative magnitudes. It sets flags indicating
whether exponent_a is greater than exponent_b, whether they are equal,
whether mantissa_a is greater than or equal to mantissa_b, and finally
whether operand a is greater than or equal to operand b considering both
exponent and mantissa.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:62: warning: task definition for "test_exponent_a_greater" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:77: warning: task definition for "test_exponent_a_equal" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:92: warning: task definition for "test_exponent_a_less" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:107: warning: task definition for "test_equal_exponent_mantissa_a_greater" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:122: warning: task definition for "test_equal_exponent_mantissa_a_equal" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:137: warning: task definition for "test_equal_exponent_mantissa_a_less" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:131: error: Unable to bind wire/reg/memory `dut.mantissa_a_gt_mantissa_b' in `tb_REQ_OPERAND_COMPARISON.test_equal_exponent_mantissa_a_equal'
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:131: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:116: error: Unable to bind wire/reg/memory `dut.mantissa_a_gt_mantissa_b' in `tb_REQ_OPERAND_COMPARISON.test_equal_exponent_mantissa_a_greater'
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:116: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:146: error: Unable to bind wire/reg/memory `dut.mantissa_a_lt_mantissa_b' in `tb_REQ_OPERAND_COMPARISON.test_equal_exponent_mantissa_a_less'
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:146: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:86: error: Unable to bind wire/reg/memory `dut.exponent_a_gt_exponent_b' in `tb_REQ_OPERAND_COMPARISON.test_exponent_a_equal'
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:86: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:71: error: Unable to bind wire/reg/memory `dut.exponent_a_gt_exponent_b' in `tb_REQ_OPERAND_COMPARISON.test_exponent_a_greater'
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:71: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:101: error: Unable to bind wire/reg/memory `dut.exponent_a_gt_exponent_b' in `tb_REQ_OPERAND_COMPARISON.test_exponent_a_less'
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_COMPARISON.sv:101: error: Unable to elaborate condition expression.
12 error(s) during elaboration.
