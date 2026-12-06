### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:161: warning: task definition for "respond_iwb" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:168: warning: task definition for "respond_dwb" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:313: warning: task definition for "read_prodl_to_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:317: warning: task definition for "read_prodh_to_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:324: warning: task definition for "wait_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:346: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:344: error: Port ``exp_prodl'' has already been declared a port.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:364: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:364: internal error: How can there be an unpacked range here?

/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:365: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:368: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:369: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:377: warning: task definition for "test_write_prodl" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:433: warning: task definition for "test_write_prodh" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:487: warning: task definition for "test_multiply_zero_operand" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:562: warning: task definition for "test_multiply_nonzero_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:670: warning: task definition for "test_multiply_maximum_operands" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:722: warning: task definition for "test_multiply_operation" has an empty port declaration list!
