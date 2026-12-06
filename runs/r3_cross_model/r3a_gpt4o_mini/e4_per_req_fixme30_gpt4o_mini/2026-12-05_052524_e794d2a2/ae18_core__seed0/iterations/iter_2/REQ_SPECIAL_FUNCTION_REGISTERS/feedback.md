### Requirement Group `[REQ_SPECIAL_FUNCTION_REGISTERS]`
Requirement: The core provides access to special function registers (SFRs) through the data memory address space. SFRs include STATUS, WREG, BSR, FSRs, PROD, PRNG, TABLAT, TBLPTR, PCL, PCLATH, PCLATU, STKPTR, TOS, and WDTCON. Reads from SFRs return the current register values, and writes update the corresponding registers.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:114: warning: task definition for "test_sfr_read_write" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:64: error: reg dwb_adr_o; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:64: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:64:      : Port 8 (dwb_adr_o) of ae18_core is connected to dwb_adr_o
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:65: error: reg dwb_dat_o; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:65: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:65:      : Port 9 (dwb_dat_o) of ae18_core is connected to dwb_dat_o
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:66: error: reg dwb_stb_o; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:66: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:66:      : Port 10 (dwb_stb_o) of ae18_core is connected to dwb_stb_o
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:67: error: reg dwb_we_o; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:67: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:67:      : Port 11 (dwb_we_o) of ae18_core is connected to dwb_we_o
8 error(s) during elaboration.
