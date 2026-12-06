### Requirement Group `[REQ_INSTRUCTION_FETCH]`
Requirement: The core fetches instructions from instruction memory via the Wishbone bus. It drives the instruction address, strobe, and byte selects during the fetch sequence. The fetched data is latched into the instruction pipeline registers (rROMLAT, rIREG). The instruction fetch address is updated based on the current program counter or interrupt vector.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:88: warning: task definition for "init_instr_mem" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:96: warning: task definition for "init_data_mem" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:109: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:126: warning: task definition for "handle_data_bus" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:173: warning: task definition for "check_sel" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:180: warning: task definition for "check_we" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:187: warning: task definition for "check_stb" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:198: warning: task definition for "test_fetch_q3" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:246: warning: task definition for "test_fetch_q1" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:305: warning: task definition for "test_fetch_high_isr" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:360: warning: task definition for "test_fetch_low_isr" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:460: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:460: error: Malformed event control expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:460: error: Invalid event control.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:412: warning: task definition for "test_fetch_table_read" has an empty port declaration list!
