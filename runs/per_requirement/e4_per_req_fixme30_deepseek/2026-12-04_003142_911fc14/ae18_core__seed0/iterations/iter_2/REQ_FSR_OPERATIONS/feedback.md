### Requirement Group `[REQ_FSR_OPERATIONS]`
Requirement: The core supports indirect addressing through FSR0, FSR1, and FSR2. The FSRs can be pre-incremented, post-incremented, post-decremented, or used with an offset from the W register. The FSRs can also be loaded via the LFSR instruction or written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:158: error: dwb_adr_o is not a valid l-value in tb_REQ_FSR_OPERATIONS.write_fsr.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:23:      : dwb_adr_o is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:159: error: dwb_dat_o is not a valid l-value in tb_REQ_FSR_OPERATIONS.write_fsr.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:24:      : dwb_dat_o is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:160: error: dwb_stb_o is not a valid l-value in tb_REQ_FSR_OPERATIONS.write_fsr.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:25:      : dwb_stb_o is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:161: error: dwb_we_o is not a valid l-value in tb_REQ_FSR_OPERATIONS.write_fsr.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:25:      : dwb_we_o is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:165: error: dwb_stb_o is not a valid l-value in tb_REQ_FSR_OPERATIONS.write_fsr.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:25:      : dwb_stb_o is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:166: error: dwb_we_o is not a valid l-value in tb_REQ_FSR_OPERATIONS.write_fsr.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:25:      : dwb_we_o is declared here as wire.
6 error(s) during elaboration.
