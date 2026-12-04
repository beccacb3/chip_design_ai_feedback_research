### Requirement Group `[REQ_MULTIPLY]`
Requirement: The core supports 8x8 unsigned multiplication. The product is stored in the PRODH and PRODL registers. The product registers can also be written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:115: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:131: warning: task definition for "test_multiply_operation" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:161: warning: task definition for "test_write_prodh" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:175: warning: task definition for "test_write_prodl" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:189: warning: task definition for "test_multiply_zero_operand" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:218: warning: task definition for "test_multiply_nonzero_operands" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:247: warning: task definition for "test_multiply_maximum_operands" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:36: error: reg dwb_dat_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:36: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:36:      : Port 9 (dwb_dat_o) of ae18_core is connected to dwb_dat_o
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:37: error: reg dwb_stb_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:37: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:37:      : Port 10 (dwb_stb_o) of ae18_core is connected to dwb_stb_o
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:38: error: reg dwb_we_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:38: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_MULTIPLY.sv:38:      : Port 11 (dwb_we_o) of ae18_core is connected to dwb_we_o
6 error(s) during elaboration.
