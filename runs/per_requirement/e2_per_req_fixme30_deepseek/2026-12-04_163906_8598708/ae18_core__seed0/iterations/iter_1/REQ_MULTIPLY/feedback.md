### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:85: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:120: warning: task definition for "test_multiply_operation" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:150: warning: task definition for "test_write_prodh" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:163: warning: task definition for "test_write_prodl" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:176: warning: task definition for "test_multiply_zero_operand" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:203: warning: task definition for "test_multiply_nonzero_operands" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:230: warning: task definition for "test_multiply_maximum_operands" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:245: error: Unable to bind wire/reg/memory `aPRODH' in `tb_REQ_MULTIPLY.test_multiply_maximum_operands'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:246: error: Unable to bind wire/reg/memory `aPRODL' in `tb_REQ_MULTIPLY.test_multiply_maximum_operands'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:218: error: Unable to bind wire/reg/memory `aPRODH' in `tb_REQ_MULTIPLY.test_multiply_nonzero_operands'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:219: error: Unable to bind wire/reg/memory `aPRODL' in `tb_REQ_MULTIPLY.test_multiply_nonzero_operands'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:138: error: Unable to bind wire/reg/memory `aPRODH' in `tb_REQ_MULTIPLY.test_multiply_operation'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:139: error: Unable to bind wire/reg/memory `aPRODL' in `tb_REQ_MULTIPLY.test_multiply_operation'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:191: error: Unable to bind wire/reg/memory `aPRODH' in `tb_REQ_MULTIPLY.test_multiply_zero_operand'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:192: error: Unable to bind wire/reg/memory `aPRODL' in `tb_REQ_MULTIPLY.test_multiply_zero_operand'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:154: error: Unable to bind wire/reg/memory `aPRODH' in `tb_REQ_MULTIPLY.test_write_prodh'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:156: error: Unable to bind wire/reg/memory `aPRODH' in `tb_REQ_MULTIPLY.test_write_prodh'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:167: error: Unable to bind wire/reg/memory `aPRODL' in `tb_REQ_MULTIPLY.test_write_prodl'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:169: error: Unable to bind wire/reg/memory `aPRODL' in `tb_REQ_MULTIPLY.test_write_prodl'
12 error(s) during elaboration.
