### Requirement Group `[REQ_FSR_OPERATIONS]`
Requirement: The core supports indirect addressing through FSR0, FSR1, and FSR2. The FSRs can be pre-incremented, post-incremented, post-decremented, or used with an offset from the W register. The FSRs can also be loaded via the LFSR instruction or written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:40: error: reg dwb_adr_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:40: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:40:      : Port 8 (dwb_adr_o) of ae18_core is connected to dwb_adr_o
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:41: error: reg dwb_dat_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:41: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:41:      : Port 9 (dwb_dat_o) of ae18_core is connected to dwb_dat_o
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:42: error: reg dwb_stb_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:42: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:42:      : Port 10 (dwb_stb_o) of ae18_core is connected to dwb_stb_o
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:43: error: reg dwb_we_o; cannot be driven by primitives or continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:43: error: Output port expression must support continuous assignment.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:43:      : Port 11 (dwb_we_o) of ae18_core is connected to dwb_we_o
8 error(s) during elaboration.
